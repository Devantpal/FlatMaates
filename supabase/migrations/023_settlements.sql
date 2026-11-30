-- 023_settlements.sql
-- Phase 4.2: Settlements (explicit repayment records; does NOT mutate ledger_entries or expenses).

CREATE TYPE public.settlement_status AS ENUM (
  'PENDING',
  'COMPLETED',
  'CANCELLED'
);

CREATE TABLE public.settlements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  from_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  to_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  status public.settlement_status NOT NULL DEFAULT 'PENDING',
  payment_method public.payment_method NOT NULL DEFAULT 'UPI',
  reference text NULL CHECK (
    reference IS NULL
    OR (char_length(trim(reference)) >= 1 AND char_length(reference) <= 128)
  ),
  note text NULL CHECK (
    note IS NULL
    OR char_length(note) <= 240
  ),
  initiated_at timestamptz NOT NULL DEFAULT now(),
  confirmed_at timestamptz NULL,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_settlements_distinct_members
    CHECK (from_member_id <> to_member_id),
  CONSTRAINT chk_settlements_confirmed_consistency CHECK (
    (status = 'COMPLETED' AND confirmed_at IS NOT NULL)
    OR (status IN ('PENDING', 'CANCELLED') AND confirmed_at IS NULL)
  )
);

CREATE INDEX idx_settlements_flat_initiated
  ON public.settlements(flat_id, initiated_at DESC);

CREATE INDEX idx_settlements_flat_status
  ON public.settlements(flat_id, status);

CREATE TRIGGER trg_settlements_updated_at
  BEFORE UPDATE ON public.settlements
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Enforce immutable financial fields, lifecycle rules, and no hard DELETE.
CREATE OR REPLACE FUNCTION public.enforce_settlement_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Settlements are financial history; DELETE is forbidden'
      USING ERRCODE = '42501';
  END IF;

  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'settlements.flat_id is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.from_member_id IS DISTINCT FROM OLD.from_member_id THEN
    RAISE EXCEPTION 'settlements.from_member_id is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.to_member_id IS DISTINCT FROM OLD.to_member_id THEN
    RAISE EXCEPTION 'settlements.to_member_id is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.amount_paise IS DISTINCT FROM OLD.amount_paise THEN
    RAISE EXCEPTION 'settlements.amount_paise is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'settlements.created_by is immutable' USING ERRCODE = '42501';
  END IF;
  IF NEW.initiated_at IS DISTINCT FROM OLD.initiated_at THEN
    RAISE EXCEPTION 'settlements.initiated_at is immutable' USING ERRCODE = '42501';
  END IF;

  IF OLD.status IN ('COMPLETED', 'CANCELLED') AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Finalized settlement (%) cannot transition to %', OLD.status, NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_settlements_immutable
  BEFORE UPDATE OR DELETE ON public.settlements
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_settlement_immutability();

-- 1. Create a PENDING settlement atomically.
CREATE OR REPLACE FUNCTION public.create_settlement(
  p_flat_id uuid,
  p_from_member_id uuid,
  p_to_member_id uuid,
  p_amount_paise bigint,
  p_payment_method public.payment_method DEFAULT 'UPI',
  p_reference text DEFAULT NULL,
  p_note text DEFAULT NULL
)
RETURNS public.settlements
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_flat_status public.flat_status;
  v_from public.flat_members;
  v_to public.flat_members;
  v_is_admin boolean;
  v_settlement public.settlements;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_amount_paise IS NULL OR p_amount_paise <= 0 THEN
    RAISE EXCEPTION 'Settlement amount_paise must be > 0' USING ERRCODE = '22023';
  END IF;

  IF p_from_member_id IS NULL OR p_to_member_id IS NULL OR p_from_member_id = p_to_member_id THEN
    RAISE EXCEPTION 'from_member_id and to_member_id must be distinct' USING ERRCODE = '22023';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot create settlements for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.is_flat_member(p_flat_id, v_uid) THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_from
  FROM public.flat_members fm
  WHERE fm.id = p_from_member_id;

  IF v_from.id IS NULL OR v_from.flat_id <> p_flat_id OR v_from.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Sender must be an ACTIVE member of this flat' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_to
  FROM public.flat_members fm
  WHERE fm.id = p_to_member_id;

  IF v_to.id IS NULL OR v_to.flat_id <> p_flat_id OR v_to.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Recipient must be an ACTIVE member of this flat' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(p_flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]);
  IF NOT v_is_admin AND v_from.user_id <> v_uid THEN
    RAISE EXCEPTION 'Members can only initiate settlements where they are the sender'
      USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.settlements (
    flat_id,
    from_member_id,
    to_member_id,
    amount_paise,
    status,
    payment_method,
    reference,
    note,
    created_by
  )
  VALUES (
    p_flat_id,
    p_from_member_id,
    p_to_member_id,
    p_amount_paise,
    'PENDING',
    p_payment_method,
    NULLIF(trim(COALESCE(p_reference, '')), ''),
    NULLIF(trim(COALESCE(p_note, '')), ''),
    v_uid
  )
  RETURNING * INTO v_settlement;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    p_flat_id,
    v_uid,
    'SETTLEMENT_CREATED',
    'settlement',
    v_settlement.id,
    jsonb_build_object(
      'settlement_id', v_settlement.id,
      'from_member_id', v_settlement.from_member_id,
      'to_member_id', v_settlement.to_member_id,
      'amount_paise', v_settlement.amount_paise,
      'payment_method', v_settlement.payment_method,
      'reference', v_settlement.reference
    )
  );

  RETURN v_settlement;
END;
$$;

-- 2. Complete a PENDING settlement atomically (PENDING -> COMPLETED).
CREATE OR REPLACE FUNCTION public.complete_settlement(
  p_settlement_id uuid,
  p_payment_method public.payment_method DEFAULT NULL,
  p_reference text DEFAULT NULL
)
RETURNS public.settlements
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_settlement public.settlements;
  v_updated public.settlements;
  v_is_admin boolean;
  v_is_participant boolean;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_settlement
  FROM public.settlements
  WHERE id = p_settlement_id
  FOR UPDATE;

  IF v_settlement.id IS NULL THEN
    RAISE EXCEPTION 'Settlement not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_flat_member(v_settlement.flat_id, v_uid) THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(v_settlement.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]);
  SELECT EXISTS (
    SELECT 1 FROM public.flat_members fm
    WHERE fm.id IN (v_settlement.from_member_id, v_settlement.to_member_id)
      AND fm.user_id = v_uid
      AND fm.status = 'ACTIVE'
  ) INTO v_is_participant;

  IF NOT v_is_admin AND NOT v_is_participant THEN
    RAISE EXCEPTION 'Not authorized to complete this settlement' USING ERRCODE = '42501';
  END IF;

  IF v_settlement.status <> 'PENDING' THEN
    RAISE EXCEPTION 'Only PENDING settlements can be completed (current: %)', v_settlement.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.settlements
  SET status = 'COMPLETED',
      confirmed_at = now(),
      payment_method = COALESCE(p_payment_method, v_settlement.payment_method),
      reference = COALESCE(NULLIF(trim(COALESCE(p_reference, '')), ''), v_settlement.reference)
  WHERE id = v_settlement.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'SETTLEMENT_COMPLETED',
    'settlement',
    v_updated.id,
    jsonb_build_object('status', v_settlement.status),
    jsonb_build_object(
      'settlement_id', v_updated.id,
      'status', v_updated.status,
      'amount_paise', v_updated.amount_paise,
      'from_member_id', v_updated.from_member_id,
      'to_member_id', v_updated.to_member_id,
      'payment_method', v_updated.payment_method,
      'reference', v_updated.reference,
      'confirmed_at', v_updated.confirmed_at
    )
  );

  RETURN v_updated;
END;
$$;

-- 3. Cancel a PENDING settlement atomically (PENDING -> CANCELLED).
CREATE OR REPLACE FUNCTION public.cancel_settlement(p_settlement_id uuid)
RETURNS public.settlements
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_settlement public.settlements;
  v_updated public.settlements;
  v_is_admin boolean;
  v_is_sender boolean;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_settlement
  FROM public.settlements
  WHERE id = p_settlement_id
  FOR UPDATE;

  IF v_settlement.id IS NULL THEN
    RAISE EXCEPTION 'Settlement not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_flat_member(v_settlement.flat_id, v_uid) THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(v_settlement.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]);
  SELECT EXISTS (
    SELECT 1 FROM public.flat_members fm
    WHERE fm.id = v_settlement.from_member_id
      AND fm.user_id = v_uid
      AND fm.status = 'ACTIVE'
  ) INTO v_is_sender;

  IF NOT v_is_admin AND v_settlement.created_by <> v_uid AND NOT v_is_sender THEN
    RAISE EXCEPTION 'Not authorized to cancel this settlement' USING ERRCODE = '42501';
  END IF;

  IF v_settlement.status <> 'PENDING' THEN
    RAISE EXCEPTION 'Only PENDING settlements can be cancelled (current: %)', v_settlement.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.settlements
  SET status = 'CANCELLED',
      confirmed_at = NULL
  WHERE id = v_settlement.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'SETTLEMENT_CANCELLED',
    'settlement',
    v_updated.id,
    jsonb_build_object('status', v_settlement.status),
    jsonb_build_object(
      'settlement_id', v_updated.id,
      'status', v_updated.status,
      'amount_paise', v_updated.amount_paise,
      'from_member_id', v_updated.from_member_id,
      'to_member_id', v_updated.to_member_id
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.create_settlement(uuid, uuid, uuid, bigint, public.payment_method, text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.complete_settlement(uuid, public.payment_method, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cancel_settlement(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.create_settlement(uuid, uuid, uuid, bigint, public.payment_method, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.complete_settlement(uuid, public.payment_method, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_settlement(uuid) TO authenticated;

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.settlements FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.settlements TO authenticated;

ALTER TABLE public.settlements ENABLE ROW LEVEL SECURITY;

CREATE POLICY settlements_select_member
  ON public.settlements
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));
