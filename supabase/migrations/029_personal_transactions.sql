-- 029_personal_transactions.sql
-- Phase 6.1: Personal Transaction Foundation.
-- Completely isolated from shared-flat expenses, expense_splits, ledger_entries,
-- settlements, member_balances, member_outstanding_balances, and monthly_statements.

CREATE TYPE public.personal_transaction_status AS ENUM (
  'RECORDED',
  'CANCELLED'
);

CREATE TABLE public.personal_transactions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  from_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  to_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  description text NULL CHECK (
    description IS NULL
    OR (char_length(trim(description)) >= 1 AND char_length(description) <= 240)
  ),
  status public.personal_transaction_status NOT NULL DEFAULT 'RECORDED',
  occurred_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_personal_transactions_distinct_members
    CHECK (from_member_id <> to_member_id),
  CONSTRAINT chk_personal_transactions_occurred_at
    CHECK (occurred_at <= created_at + interval '5 minutes')
);

CREATE INDEX idx_personal_transactions_flat_occurred
  ON public.personal_transactions(flat_id, occurred_at DESC);

CREATE INDEX idx_personal_transactions_flat_status
  ON public.personal_transactions(flat_id, status);

CREATE INDEX idx_personal_transactions_from_member
  ON public.personal_transactions(from_member_id, occurred_at DESC);

CREATE INDEX idx_personal_transactions_to_member
  ON public.personal_transactions(to_member_id, occurred_at DESC);

CREATE TRIGGER trg_personal_transactions_updated_at
  BEFORE UPDATE ON public.personal_transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- IMMUTABILITY & LIFECYCLE TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION public.enforce_personal_transaction_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Personal transactions are financial history; DELETE is forbidden'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.flat_id IS DISTINCT FROM OLD.flat_id
     OR NEW.from_member_id IS DISTINCT FROM OLD.from_member_id
     OR NEW.to_member_id IS DISTINCT FROM OLD.to_member_id
     OR NEW.amount_paise IS DISTINCT FROM OLD.amount_paise
     OR NEW.description IS DISTINCT FROM OLD.description
     OR NEW.occurred_at IS DISTINCT FROM OLD.occurred_at
     OR NEW.created_by IS DISTINCT FROM OLD.created_by
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Personal transaction financial identity fields are immutable'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'CANCELLED' AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Cancelled personal transaction cannot transition to %', NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_personal_transactions_immutable
  BEFORE UPDATE OR DELETE ON public.personal_transactions
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_personal_transaction_immutability();

-- ============================================================================
-- GRANTS & ROW LEVEL SECURITY
-- ============================================================================

REVOKE ALL ON public.personal_transactions FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.personal_transactions TO authenticated;

ALTER TABLE public.personal_transactions ENABLE ROW LEVEL SECURITY;

CREATE POLICY personal_transactions_select
  ON public.personal_transactions
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

-- ============================================================================
-- AUTHORITATIVE RPC: CREATE PERSONAL TRANSACTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_personal_transaction(
  p_flat_id uuid,
  p_from_member_id uuid,
  p_to_member_id uuid,
  p_amount_paise bigint,
  p_description text DEFAULT NULL,
  p_occurred_at timestamptz DEFAULT now()
)
RETURNS public.personal_transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_flat_status public.flat_status;
  v_caller public.flat_members;
  v_from public.flat_members;
  v_to public.flat_members;
  v_is_admin boolean;
  v_clean_desc text;
  v_effective_occurred_at timestamptz;
  v_tx public.personal_transactions;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot record personal transactions for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_caller
  FROM public.flat_members fm
  WHERE fm.flat_id = p_flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE';

  IF v_caller.id IS NULL THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  IF p_from_member_id IS NULL OR p_to_member_id IS NULL THEN
    RAISE EXCEPTION 'Both sender and receiver are required' USING ERRCODE = '22023';
  END IF;

  IF p_from_member_id = p_to_member_id THEN
    RAISE EXCEPTION 'Sender and receiver must be different members'
      USING ERRCODE = '22023';
  END IF;

  IF p_amount_paise IS NULL OR p_amount_paise <= 0 THEN
    RAISE EXCEPTION 'Personal transaction amount must be positive'
      USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_from
  FROM public.flat_members fm
  WHERE fm.id = p_from_member_id
    AND fm.flat_id = p_flat_id
    AND fm.status = 'ACTIVE';

  IF v_from.id IS NULL THEN
    RAISE EXCEPTION 'Sender must be an active member of the same flat'
      USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_to
  FROM public.flat_members fm
  WHERE fm.id = p_to_member_id
    AND fm.flat_id = p_flat_id
    AND fm.status = 'ACTIVE';

  IF v_to.id IS NULL THEN
    RAISE EXCEPTION 'Receiver must be an active member of the same flat'
      USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(
    p_flat_id,
    v_uid,
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  );

  IF NOT v_is_admin AND v_caller.id NOT IN (p_from_member_id, p_to_member_id) THEN
    RAISE EXCEPTION 'Members can only record personal transactions involving themselves'
      USING ERRCODE = '42501';
  END IF;

  v_effective_occurred_at := COALESCE(p_occurred_at, now());
  IF v_effective_occurred_at > now() + interval '5 minutes' THEN
    RAISE EXCEPTION 'occurred_at cannot be in the future'
      USING ERRCODE = '22023';
  END IF;

  v_clean_desc := NULLIF(trim(p_description), '');

  INSERT INTO public.personal_transactions (
    flat_id,
    from_member_id,
    to_member_id,
    amount_paise,
    description,
    status,
    occurred_at,
    created_by
  )
  VALUES (
    p_flat_id,
    p_from_member_id,
    p_to_member_id,
    p_amount_paise,
    v_clean_desc,
    'RECORDED',
    v_effective_occurred_at,
    v_uid
  )
  RETURNING * INTO v_tx;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    p_flat_id,
    v_uid,
    'PERSONAL_TRANSACTION_CREATED',
    'personal_transaction',
    v_tx.id,
    jsonb_build_object(
      'flat_id', v_tx.flat_id,
      'from_member_id', v_tx.from_member_id,
      'to_member_id', v_tx.to_member_id,
      'amount_paise', v_tx.amount_paise,
      'status', v_tx.status,
      'occurred_at', v_tx.occurred_at
    )
  );

  RETURN v_tx;
END;
$$;

REVOKE ALL ON FUNCTION public.create_personal_transaction(
  uuid, uuid, uuid, bigint, text, timestamptz
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_personal_transaction(
  uuid, uuid, uuid, bigint, text, timestamptz
) TO authenticated;

-- ============================================================================
-- AUTHORITATIVE RPC: CANCEL PERSONAL TRANSACTION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cancel_personal_transaction(
  p_transaction_id uuid
)
RETURNS public.personal_transactions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_tx public.personal_transactions;
  v_flat_status public.flat_status;
  v_is_admin boolean;
  v_updated public.personal_transactions;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_tx
  FROM public.personal_transactions pt
  WHERE pt.id = p_transaction_id
  FOR UPDATE;

  IF v_tx.id IS NULL THEN
    RAISE EXCEPTION 'Personal transaction not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = v_tx.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot cancel personal transaction in an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.is_flat_member(v_tx.flat_id, v_uid) THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(
    v_tx.flat_id,
    v_uid,
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  );

  IF NOT v_is_admin AND v_tx.created_by <> v_uid THEN
    RAISE EXCEPTION 'Only OWNER, ADMIN, or the creator can cancel this personal transaction'
      USING ERRCODE = '42501';
  END IF;

  IF v_tx.status <> 'RECORDED' THEN
    RAISE EXCEPTION 'Only RECORDED personal transactions can be cancelled (got %)', v_tx.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.personal_transactions
  SET status = 'CANCELLED'
  WHERE id = v_tx.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'PERSONAL_TRANSACTION_CANCELLED',
    'personal_transaction',
    v_updated.id,
    jsonb_build_object('status', v_tx.status),
    jsonb_build_object(
      'status', v_updated.status,
      'amount_paise', v_updated.amount_paise
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_personal_transaction(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_personal_transaction(uuid) TO authenticated;
