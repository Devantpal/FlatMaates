-- 031_personal_repayments.sql
-- Phase 6.4: Personal Repayment Backend Foundation.
-- Completely isolated from shared-flat expenses, expense_splits, ledger_entries,
-- settlements, member_balances, member_outstanding_balances, and monthly_statements.

CREATE TYPE public.personal_repayment_status AS ENUM (
  'RECORDED',
  'CANCELLED'
);

CREATE TABLE public.personal_repayments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  from_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  to_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  description text NULL CHECK (
    description IS NULL
    OR (char_length(trim(description)) >= 1 AND char_length(description) <= 240)
  ),
  status public.personal_repayment_status NOT NULL DEFAULT 'RECORDED',
  occurred_at timestamptz NOT NULL DEFAULT now(),
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_personal_repayments_distinct_members
    CHECK (from_member_id <> to_member_id),
  CONSTRAINT chk_personal_repayments_occurred_at
    CHECK (occurred_at <= created_at + interval '5 minutes')
);

CREATE INDEX idx_personal_repayments_flat_occurred
  ON public.personal_repayments(flat_id, occurred_at DESC);

CREATE INDEX idx_personal_repayments_flat_status
  ON public.personal_repayments(flat_id, status);

CREATE INDEX idx_personal_repayments_from_member
  ON public.personal_repayments(from_member_id, occurred_at DESC);

CREATE INDEX idx_personal_repayments_to_member
  ON public.personal_repayments(to_member_id, occurred_at DESC);

CREATE INDEX idx_personal_repayments_pair_recorded
  ON public.personal_repayments(flat_id, from_member_id, to_member_id)
  WHERE status = 'RECORDED';

CREATE TRIGGER trg_personal_repayments_updated_at
  BEFORE UPDATE ON public.personal_repayments
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- IMMUTABILITY & LIFECYCLE TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION public.enforce_personal_repayment_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Personal repayments are financial history; DELETE is forbidden'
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
    RAISE EXCEPTION 'Personal repayment financial identity fields are immutable'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'CANCELLED' AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Cancelled personal repayment cannot transition to %', NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_personal_repayments_immutable
  BEFORE UPDATE OR DELETE ON public.personal_repayments
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_personal_repayment_immutability();

-- ============================================================================
-- GRANTS & ROW LEVEL SECURITY
-- ============================================================================

REVOKE ALL ON public.personal_repayments FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.personal_repayments TO authenticated;

ALTER TABLE public.personal_repayments ENABLE ROW LEVEL SECURITY;

CREATE POLICY personal_repayments_select
  ON public.personal_repayments
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

-- ============================================================================
-- READ-ONLY DERIVED VIEW: PERSONAL OUTSTANDING BALANCES
-- ============================================================================

CREATE OR REPLACE VIEW public.personal_outstanding_balances
WITH (security_invoker = true)
AS
WITH pair_events AS (
  SELECT
    pt.flat_id,
    LEAST(pt.from_member_id, pt.to_member_id) AS member_a_id,
    GREATEST(pt.from_member_id, pt.to_member_id) AS member_b_id,
    CASE
      WHEN pt.from_member_id < pt.to_member_id THEN pt.amount_paise
      ELSE -pt.amount_paise
    END AS delta_a_owes_b_paise
  FROM public.personal_transactions pt
  WHERE pt.status = 'RECORDED'

  UNION ALL

  SELECT
    pr.flat_id,
    LEAST(pr.from_member_id, pr.to_member_id) AS member_a_id,
    GREATEST(pr.from_member_id, pr.to_member_id) AS member_b_id,
    CASE
      WHEN pr.from_member_id < pr.to_member_id THEN -pr.amount_paise
      ELSE pr.amount_paise
    END AS delta_a_owes_b_paise
  FROM public.personal_repayments pr
  WHERE pr.status = 'RECORDED'
),
pair_net AS (
  SELECT
    pe.flat_id,
    pe.member_a_id,
    pe.member_b_id,
    SUM(pe.delta_a_owes_b_paise)::bigint AS net_a_owes_b_paise
  FROM pair_events pe
  GROUP BY pe.flat_id, pe.member_a_id, pe.member_b_id
)
SELECT
  pn.flat_id,
  CASE
    WHEN pn.net_a_owes_b_paise > 0 THEN pn.member_a_id
    ELSE pn.member_b_id
  END AS debtor_member_id,
  CASE
    WHEN pn.net_a_owes_b_paise > 0 THEN pn.member_b_id
    ELSE pn.member_a_id
  END AS creditor_member_id,
  ABS(pn.net_a_owes_b_paise)::bigint AS outstanding_paise
FROM pair_net pn
JOIN public.flat_members fm_a
  ON fm_a.id = pn.member_a_id
 AND fm_a.flat_id = pn.flat_id
 AND fm_a.status = 'ACTIVE'
JOIN public.flat_members fm_b
  ON fm_b.id = pn.member_b_id
 AND fm_b.flat_id = pn.flat_id
 AND fm_b.status = 'ACTIVE'
WHERE pn.net_a_owes_b_paise <> 0;

REVOKE ALL ON public.personal_outstanding_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.personal_outstanding_balances TO authenticated;

-- ============================================================================
-- AUTHORITATIVE RPC: CREATE PERSONAL REPAYMENT
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_personal_repayment(
  p_flat_id uuid,
  p_from_member_id uuid,
  p_to_member_id uuid,
  p_amount_paise bigint,
  p_description text DEFAULT NULL,
  p_occurred_at timestamptz DEFAULT now()
)
RETURNS uuid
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
  v_pair_low uuid;
  v_pair_high uuid;
  v_lock_key bigint;
  v_outstanding_paise bigint;
  v_repayment public.personal_repayments;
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
    RAISE EXCEPTION 'Cannot record personal repayments for an archived flat'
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
    RAISE EXCEPTION 'Both payer and receiver are required' USING ERRCODE = '22023';
  END IF;

  IF p_from_member_id = p_to_member_id THEN
    RAISE EXCEPTION 'Payer and receiver must be different members'
      USING ERRCODE = '22023';
  END IF;

  IF p_amount_paise IS NULL OR p_amount_paise <= 0 THEN
    RAISE EXCEPTION 'Personal repayment amount must be positive'
      USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_from
  FROM public.flat_members fm
  WHERE fm.id = p_from_member_id
    AND fm.flat_id = p_flat_id
    AND fm.status = 'ACTIVE';

  IF v_from.id IS NULL THEN
    RAISE EXCEPTION 'Payer must be an active member of the same flat'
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
    RAISE EXCEPTION 'Members can only record personal repayments involving themselves'
      USING ERRCODE = '42501';
  END IF;

  v_effective_occurred_at := COALESCE(p_occurred_at, now());
  IF v_effective_occurred_at > now() + interval '5 minutes' THEN
    RAISE EXCEPTION 'occurred_at cannot be in the future'
      USING ERRCODE = '22023';
  END IF;

  v_clean_desc := NULLIF(trim(p_description), '');

  -- Mandatory concurrency safety: lock normalized (flat_id, pair) BEFORE
  -- calculating authoritative outstanding balance.
  v_pair_low := LEAST(p_from_member_id, p_to_member_id);
  v_pair_high := GREATEST(p_from_member_id, p_to_member_id);
  v_lock_key := hashtextextended(
    p_flat_id::text || ':' || v_pair_low::text || ':' || v_pair_high::text,
    0
  );
  PERFORM pg_advisory_xact_lock(v_lock_key);

  SELECT (
    COALESCE((
      SELECT SUM(
        CASE
          WHEN pt.from_member_id = p_from_member_id AND pt.to_member_id = p_to_member_id
            THEN pt.amount_paise
          WHEN pt.from_member_id = p_to_member_id AND pt.to_member_id = p_from_member_id
            THEN -pt.amount_paise
          ELSE 0
        END
      )
      FROM public.personal_transactions pt
      WHERE pt.flat_id = p_flat_id
        AND pt.status = 'RECORDED'
        AND (
          (pt.from_member_id = p_from_member_id AND pt.to_member_id = p_to_member_id)
          OR (pt.from_member_id = p_to_member_id AND pt.to_member_id = p_from_member_id)
        )
    ), 0)
    -
    COALESCE((
      SELECT SUM(
        CASE
          WHEN pr.from_member_id = p_from_member_id AND pr.to_member_id = p_to_member_id
            THEN pr.amount_paise
          WHEN pr.from_member_id = p_to_member_id AND pr.to_member_id = p_from_member_id
            THEN -pr.amount_paise
          ELSE 0
        END
      )
      FROM public.personal_repayments pr
      WHERE pr.flat_id = p_flat_id
        AND pr.status = 'RECORDED'
        AND (
          (pr.from_member_id = p_from_member_id AND pr.to_member_id = p_to_member_id)
          OR (pr.from_member_id = p_to_member_id AND pr.to_member_id = p_from_member_id)
        )
    ), 0)
  )::bigint INTO v_outstanding_paise;

  IF v_outstanding_paise <= 0 THEN
    RAISE EXCEPTION 'No outstanding personal balance owed by payer to receiver'
      USING ERRCODE = 'P0001';
  END IF;

  IF p_amount_paise > v_outstanding_paise THEN
    RAISE EXCEPTION 'Repayment amount (% paise) exceeds outstanding balance (% paise)',
      p_amount_paise, v_outstanding_paise
      USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.personal_repayments (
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
  RETURNING * INTO v_repayment;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    p_flat_id,
    v_uid,
    'PERSONAL_REPAYMENT_CREATED',
    'personal_repayment',
    v_repayment.id,
    jsonb_build_object(
      'flat_id', v_repayment.flat_id,
      'from_member_id', v_repayment.from_member_id,
      'to_member_id', v_repayment.to_member_id,
      'amount_paise', v_repayment.amount_paise,
      'status', v_repayment.status,
      'occurred_at', v_repayment.occurred_at
    )
  );

  RETURN v_repayment.id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_personal_repayment(
  uuid, uuid, uuid, bigint, text, timestamptz
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_personal_repayment(
  uuid, uuid, uuid, bigint, text, timestamptz
) TO authenticated;

-- ============================================================================
-- AUTHORITATIVE RPC: CANCEL PERSONAL REPAYMENT
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cancel_personal_repayment(
  p_repayment_id uuid
)
RETURNS public.personal_repayments
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_rep public.personal_repayments;
  v_flat_status public.flat_status;
  v_is_admin boolean;
  v_updated public.personal_repayments;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_rep
  FROM public.personal_repayments pr
  WHERE pr.id = p_repayment_id
  FOR UPDATE;

  IF v_rep.id IS NULL THEN
    RAISE EXCEPTION 'Personal repayment not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = v_rep.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot cancel personal repayment in an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.is_flat_member(v_rep.flat_id, v_uid) THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  v_is_admin := public.has_flat_role(
    v_rep.flat_id,
    v_uid,
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  );

  IF NOT v_is_admin AND v_rep.created_by <> v_uid THEN
    RAISE EXCEPTION 'Only OWNER, ADMIN, or the creator can cancel this personal repayment'
      USING ERRCODE = '42501';
  END IF;

  IF v_rep.status <> 'RECORDED' THEN
    RAISE EXCEPTION 'Only RECORDED personal repayments can be cancelled (got %)', v_rep.status
      USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.personal_repayments
  SET status = 'CANCELLED'
  WHERE id = v_rep.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'PERSONAL_REPAYMENT_CANCELLED',
    'personal_repayment',
    v_updated.id,
    jsonb_build_object('status', v_rep.status),
    jsonb_build_object(
      'status', v_updated.status,
      'amount_paise', v_updated.amount_paise
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_personal_repayment(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cancel_personal_repayment(uuid) TO authenticated;
