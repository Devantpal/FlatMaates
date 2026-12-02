-- ============================================================================
-- Migration 042: Flat Administration, Member Removal Reason, Expense
-- Cancellation, Balance Recalculation, and PDF Audit Logging
-- ============================================================================

-- 1. Add controlled cancellation columns to public.expenses
ALTER TABLE public.expenses
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'ACTIVE'
    CHECK (status IN ('ACTIVE', 'CANCELLED')),
  ADD COLUMN IF NOT EXISTS cancelled_at timestamptz NULL,
  ADD COLUMN IF NOT EXISTS cancelled_by uuid NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  ADD COLUMN IF NOT EXISTS cancellation_reason text NULL;

-- Update immutability trigger: allow ONLY ACTIVE -> CANCELLED transition
-- while keeping all financial amounts, identity, and timestamps immutable.
CREATE OR REPLACE FUNCTION public.prevent_expense_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Official expenses cannot be deleted; use cancel_expense()'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'ACTIVE'
     AND NEW.status = 'CANCELLED'
     AND NEW.id = OLD.id
     AND NEW.flat_id = OLD.flat_id
     AND NEW.expense_draft_id IS NOT DISTINCT FROM OLD.expense_draft_id
     AND NEW.payment_event_id IS NOT DISTINCT FROM OLD.payment_event_id
     AND NEW.bill_instance_id IS NOT DISTINCT FROM OLD.bill_instance_id
     AND NEW.created_by = OLD.created_by
     AND NEW.payer_member_id IS NOT DISTINCT FROM OLD.payer_member_id
     AND NEW.amount_paise = OLD.amount_paise
     AND NEW.description = OLD.description
     AND NEW.category = OLD.category
     AND NEW.occurred_at = OLD.occurred_at
     AND NEW.created_at = OLD.created_at THEN
    RETURN NEW;
  END IF;

  RAISE EXCEPTION 'Official expenses are immutable financial records; use a controlled cancellation workflow'
    USING ERRCODE = '42501';
END;
$$;

-- 2. Server-authoritative Expense Cancellation RPC (OWNER or ADMIN only)
CREATE OR REPLACE FUNCTION public.cancel_expense(
  p_expense_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_expense public.expenses;
  v_flat_status public.flat_status;
  v_is_admin boolean;
  v_clean_reason text := NULLIF(trim(COALESCE(p_reason, '')), '');
  v_now timestamptz := now();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_expense
  FROM public.expenses
  WHERE id = p_expense_id
  FOR UPDATE;

  IF v_expense.id IS NULL THEN
    RAISE EXCEPTION 'Expense not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT status INTO v_flat_status
  FROM public.flats
  WHERE id = v_expense.flat_id;

  IF v_flat_status IS DISTINCT FROM 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot cancel expenses in an archived flat' USING ERRCODE = 'P0001';
  END IF;

  v_is_admin := public.has_flat_role(
    v_expense.flat_id,
    v_uid,
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  );

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can cancel expenses' USING ERRCODE = '42501';
  END IF;

  IF v_expense.status = 'CANCELLED' THEN
    RAISE EXCEPTION 'Expense is already cancelled' USING ERRCODE = 'P0001';
  END IF;

  UPDATE public.expenses
  SET status = 'CANCELLED',
      cancelled_at = v_now,
      cancelled_by = v_uid,
      cancellation_reason = v_clean_reason,
      updated_at = v_now
  WHERE id = v_expense.id;

  INSERT INTO public.audit_logs (
    flat_id,
    actor_user_id,
    action,
    entity_type,
    entity_id,
    before_data,
    after_data
  )
  VALUES (
    v_expense.flat_id,
    v_uid,
    'EXPENSE_CANCELLED',
    'expense',
    v_expense.id,
    jsonb_build_object(
      'status', v_expense.status,
      'amount_paise', v_expense.amount_paise,
      'description', v_expense.description
    ),
    jsonb_build_object(
      'status', 'CANCELLED',
      'cancelled_at', v_now,
      'cancelled_by', v_uid,
      'reason', v_clean_reason
    )
  );

  RETURN jsonb_build_object(
    'id', v_expense.id,
    'flat_id', v_expense.flat_id,
    'status', 'CANCELLED',
    'cancelled_at', v_now,
    'cancelled_by', v_uid,
    'cancellation_reason', v_clean_reason
  );
END;
$$;

REVOKE ALL ON FUNCTION public.cancel_expense(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.cancel_expense(uuid, text) TO authenticated;

-- 3. Update member_outstanding_balances to exclude CANCELLED expenses
CREATE OR REPLACE VIEW public.member_outstanding_balances
WITH (security_invoker = true)
AS
WITH ledger_agg AS (
  SELECT
    le.flat_id,
    le.member_id,
    COALESCE(SUM(CASE WHEN le.entry_type = 'CREDIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS credit_paise,
    COALESCE(SUM(CASE WHEN le.entry_type = 'DEBIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS debit_paise
  FROM public.ledger_entries le
  JOIN public.expenses e ON e.id = le.expense_id
  WHERE e.status = 'ACTIVE'
  GROUP BY le.flat_id, le.member_id
),
settlement_paid_agg AS (
  SELECT
    s.flat_id,
    s.from_member_id AS member_id,
    COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
  FROM public.settlements s
  WHERE s.status = 'COMPLETED'
  GROUP BY s.flat_id, s.from_member_id
),
settlement_received_agg AS (
  SELECT
    s.flat_id,
    s.to_member_id AS member_id,
    COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
  FROM public.settlements s
  WHERE s.status = 'COMPLETED'
  GROUP BY s.flat_id, s.to_member_id
)
SELECT
  fm.flat_id,
  fm.id AS member_id,
  COALESCE(la.credit_paise, 0)::bigint AS ledger_credit_paise,
  COALESCE(la.debit_paise, 0)::bigint AS ledger_debit_paise,
  (COALESCE(la.credit_paise, 0) - COALESCE(la.debit_paise, 0))::bigint AS ledger_balance_paise,
  COALESCE(sp.paid_paise, 0)::bigint AS settlement_paid_paise,
  COALESCE(sr.received_paise, 0)::bigint AS settlement_received_paise,
  (
    (COALESCE(la.credit_paise, 0) - COALESCE(la.debit_paise, 0))
    + COALESCE(sp.paid_paise, 0)
    - COALESCE(sr.received_paise, 0)
  )::bigint AS outstanding_balance_paise
FROM public.flat_members fm
LEFT JOIN ledger_agg la
  ON la.flat_id = fm.flat_id AND la.member_id = fm.id
LEFT JOIN settlement_paid_agg sp
  ON sp.flat_id = fm.flat_id AND sp.member_id = fm.id
LEFT JOIN settlement_received_agg sr
  ON sr.flat_id = fm.flat_id AND sr.member_id = fm.id
WHERE fm.status = 'ACTIVE';

-- 4. Member removal with reason + backward-compatible remove_member(uuid)
CREATE OR REPLACE FUNCTION public.remove_member_with_reason(
  p_member_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_target public.flat_members;
  v_is_owner boolean;
  v_is_admin boolean;
  v_left_at timestamptz := now();
  v_clean_reason text := NULLIF(trim(COALESCE(p_reason, '')), '');
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_target
  FROM public.flat_members
  WHERE id = p_member_id
  FOR UPDATE;

  IF v_target.id IS NULL OR v_target.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Active member not found' USING ERRCODE = 'P0002';
  END IF;

  v_is_owner := public.has_flat_role(v_target.flat_id, v_user_id, ARRAY['OWNER']::public.flat_role[]);
  v_is_admin := public.has_flat_role(v_target.flat_id, v_user_id, ARRAY['ADMIN']::public.flat_role[]);

  IF NOT v_is_owner AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient permissions to remove member' USING ERRCODE = '42501';
  END IF;

  IF v_is_admin AND NOT v_is_owner AND v_target.role <> 'MEMBER' THEN
    RAISE EXCEPTION 'ADMIN can only remove MEMBERs' USING ERRCODE = '42501';
  END IF;

  UPDATE public.flat_members
  SET status = 'LEFT',
      left_at = v_left_at
  WHERE id = v_target.id;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_target.flat_id,
    v_user_id,
    'MEMBER_REMOVED',
    'flat_member',
    v_target.id,
    jsonb_build_object('status', v_target.status, 'role', v_target.role, 'user_id', v_target.user_id),
    jsonb_build_object('status', 'LEFT', 'left_at', v_left_at, 'reason', v_clean_reason)
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.remove_member(p_member_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  PERFORM public.remove_member_with_reason(p_member_id, NULL);
END;
$$;

REVOKE ALL ON FUNCTION public.remove_member_with_reason(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.remove_member_with_reason(uuid, text) TO authenticated;

-- 5. PDF Generation Audit Logging RPC
CREATE OR REPLACE FUNCTION public.log_pdf_export_event(
  p_flat_id uuid,
  p_action text,
  p_entity_id uuid DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_flat_role(
    p_flat_id,
    v_uid,
    ARRAY['OWNER', 'ADMIN', 'MEMBER']::public.flat_role[]
  ) THEN
    RAISE EXCEPTION 'Access denied: active flat membership required' USING ERRCODE = '42501';
  END IF;

  IF p_action NOT IN (
    'PDF_STATEMENT_GENERATED',
    'PDF_PERSONAL_STATEMENT_GENERATED',
    'PDF_ANALYTICS_GENERATED'
  ) THEN
    RAISE EXCEPTION 'Invalid PDF audit action' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.audit_logs (
    flat_id,
    actor_user_id,
    action,
    entity_type,
    entity_id,
    after_data
  )
  VALUES (
    p_flat_id,
    v_uid,
    p_action,
    'pdf_report',
    COALESCE(p_entity_id, p_flat_id),
    COALESCE(p_metadata, '{}'::jsonb)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.log_pdf_export_event(uuid, text, uuid, jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.log_pdf_export_event(uuid, text, uuid, jsonb) TO authenticated;
