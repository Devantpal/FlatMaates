-- 025_monthly_statements.sql
-- Phase 5.1: Monthly Financial Closing & Statement Foundation.
-- Statements are immutable-when-finalized reporting/closing snapshots derived
-- from authoritative expenses, ledger_entries, and COMPLETED settlements.
-- They NEVER become a second source of truth for operational balances.

CREATE TYPE public.statement_status AS ENUM (
  'DRAFT',
  'FINALIZED'
);

CREATE TABLE public.monthly_statements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  billing_month text NOT NULL CHECK (
    billing_month ~ '^\d{4}-(0[1-9]|1[0-2])$'
    AND substring(billing_month, 1, 4)::int BETWEEN 2000 AND 2100
  ),
  period_start_at timestamptz NOT NULL,
  period_end_at timestamptz NOT NULL,
  status public.statement_status NOT NULL DEFAULT 'DRAFT',
  generated_at timestamptz NOT NULL DEFAULT now(),
  generated_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  finalized_at timestamptz NULL,
  finalized_by uuid NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  total_expense_paise bigint NOT NULL CHECK (total_expense_paise >= 0),
  total_credits_paise bigint NOT NULL CHECK (total_credits_paise >= 0),
  total_debits_paise bigint NOT NULL CHECK (total_debits_paise >= 0),
  total_completed_settlement_paise bigint NOT NULL CHECK (total_completed_settlement_paise >= 0),
  total_pending_settlement_paise bigint NOT NULL CHECK (total_pending_settlement_paise >= 0),
  total_cancelled_settlement_paise bigint NOT NULL CHECK (total_cancelled_settlement_paise >= 0),
  closing_net_balance_paise bigint NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_monthly_statements_flat_month UNIQUE (flat_id, billing_month),
  CONSTRAINT chk_monthly_statements_period CHECK (period_end_at > period_start_at),
  CONSTRAINT chk_monthly_statements_ledger_balanced CHECK (total_credits_paise = total_debits_paise),
  CONSTRAINT chk_monthly_statements_finalized_consistency CHECK (
    (status = 'FINALIZED' AND finalized_at IS NOT NULL AND finalized_by IS NOT NULL)
    OR (status = 'DRAFT' AND finalized_at IS NULL AND finalized_by IS NULL)
  )
);

CREATE INDEX idx_monthly_statements_flat_month
  ON public.monthly_statements(flat_id, billing_month DESC);

CREATE TRIGGER trg_monthly_statements_updated_at
  BEFORE UPDATE ON public.monthly_statements
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TABLE public.monthly_statement_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  statement_id uuid NOT NULL REFERENCES public.monthly_statements(id) ON DELETE RESTRICT,
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  category public.expense_category NOT NULL,
  total_paise bigint NOT NULL CHECK (total_paise >= 0),
  expense_count integer NOT NULL CHECK (expense_count >= 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_monthly_statement_categories_cat UNIQUE (statement_id, category)
);

CREATE INDEX idx_monthly_statement_categories_stmt
  ON public.monthly_statement_categories(statement_id);

CREATE TABLE public.monthly_statement_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  statement_id uuid NOT NULL REFERENCES public.monthly_statements(id) ON DELETE RESTRICT,
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  total_paid_paise bigint NOT NULL CHECK (total_paid_paise >= 0),
  total_share_paise bigint NOT NULL CHECK (total_share_paise >= 0),
  net_position_paise bigint NOT NULL,
  settlement_paid_paise bigint NOT NULL CHECK (settlement_paid_paise >= 0),
  settlement_received_paise bigint NOT NULL CHECK (settlement_received_paise >= 0),
  closing_outstanding_paise bigint NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_monthly_statement_members_member UNIQUE (statement_id, member_id)
);

CREATE INDEX idx_monthly_statement_members_stmt
  ON public.monthly_statement_members(statement_id);

-- ============================================================================
-- IMMUTABILITY TRIGGERS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.enforce_monthly_statement_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'Monthly statements cannot be deleted'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.status = 'FINALIZED' THEN
    RAISE EXCEPTION 'Finalized monthly statements are immutable'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_monthly_statements_immutable
  BEFORE UPDATE OR DELETE ON public.monthly_statements
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_monthly_statement_immutability();

CREATE OR REPLACE FUNCTION public.enforce_monthly_statement_detail_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_stmt_id uuid;
  v_status public.statement_status;
BEGIN
  v_stmt_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.statement_id ELSE NEW.statement_id END;

  SELECT ms.status INTO v_status
  FROM public.monthly_statements ms
  WHERE ms.id = v_stmt_id;

  IF v_status = 'FINALIZED' THEN
    RAISE EXCEPTION 'Finalized monthly statement details are immutable'
      USING ERRCODE = '42501';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_monthly_statement_categories_immutable
  BEFORE INSERT OR UPDATE OR DELETE ON public.monthly_statement_categories
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_monthly_statement_detail_immutability();

CREATE TRIGGER trg_monthly_statement_members_immutable
  BEFORE INSERT OR UPDATE OR DELETE ON public.monthly_statement_members
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_monthly_statement_detail_immutability();

-- ============================================================================
-- GRANTS & ROW LEVEL SECURITY
-- ============================================================================

REVOKE ALL ON public.monthly_statements FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.monthly_statement_categories FROM PUBLIC, anon, authenticated;
REVOKE ALL ON public.monthly_statement_members FROM PUBLIC, anon, authenticated;

GRANT SELECT ON public.monthly_statements TO authenticated;
GRANT SELECT ON public.monthly_statement_categories TO authenticated;
GRANT SELECT ON public.monthly_statement_members TO authenticated;

ALTER TABLE public.monthly_statements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.monthly_statement_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.monthly_statement_members ENABLE ROW LEVEL SECURITY;

CREATE POLICY monthly_statements_select
  ON public.monthly_statements
  FOR SELECT
  TO authenticated
  USING (
    (status = 'FINALIZED' AND public.is_flat_member(flat_id, auth.uid()))
    OR public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
  );

CREATE POLICY monthly_statement_categories_select
  ON public.monthly_statement_categories
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.monthly_statements ms
      WHERE ms.id = statement_id
        AND ms.flat_id = monthly_statement_categories.flat_id
        AND (
          (ms.status = 'FINALIZED' AND public.is_flat_member(ms.flat_id, auth.uid()))
          OR public.has_flat_role(ms.flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        )
    )
  );

CREATE POLICY monthly_statement_members_select
  ON public.monthly_statement_members
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.monthly_statements ms
      WHERE ms.id = statement_id
        AND ms.flat_id = monthly_statement_members.flat_id
        AND (
          (ms.status = 'FINALIZED' AND public.is_flat_member(ms.flat_id, auth.uid()))
          OR public.has_flat_role(ms.flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        )
    )
  );

-- ============================================================================
-- AUTHORITATIVE RPC: GENERATE / REFRESH DRAFT STATEMENT
-- ============================================================================

CREATE OR REPLACE FUNCTION public.generate_monthly_statement(
  p_flat_id uuid,
  p_billing_month text
)
RETURNS public.monthly_statements
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_flat_status public.flat_status;
  v_month_start timestamptz;
  v_month_end timestamptz;
  v_existing public.monthly_statements;
  v_statement public.monthly_statements;
  v_total_expense bigint := 0;
  v_total_credits bigint := 0;
  v_total_debits bigint := 0;
  v_total_completed_settlement bigint := 0;
  v_total_pending_settlement bigint := 0;
  v_total_cancelled_settlement bigint := 0;
  v_closing_net bigint := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_billing_month IS NULL
     OR p_billing_month !~ '^\d{4}-(0[1-9]|1[0-2])$'
     OR substring(p_billing_month, 1, 4)::int NOT BETWEEN 2000 AND 2100 THEN
    RAISE EXCEPTION 'Invalid billing_month format (expected YYYY-MM)'
      USING ERRCODE = '22023';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot generate statements for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_flat_role(p_flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can generate monthly statements'
      USING ERRCODE = '42501';
  END IF;

  v_month_start := to_date(p_billing_month || '-01', 'YYYY-MM-DD')::timestamp AT TIME ZONE 'UTC';
  v_month_end := v_month_start + interval '1 month';

  SELECT * INTO v_existing
  FROM public.monthly_statements ms
  WHERE ms.flat_id = p_flat_id
    AND ms.billing_month = p_billing_month
  FOR UPDATE;

  IF v_existing.id IS NOT NULL AND v_existing.status = 'FINALIZED' THEN
    RAISE EXCEPTION 'Monthly statement for % is already finalized and cannot be regenerated', p_billing_month
      USING ERRCODE = 'P0001';
  END IF;

  -- Monthly official expenses inside half-open UTC interval [start, next_month_start)
  SELECT COALESCE(SUM(e.amount_paise), 0)::bigint
  INTO v_total_expense
  FROM public.expenses e
  WHERE e.flat_id = p_flat_id
    AND e.occurred_at >= v_month_start
    AND e.occurred_at < v_month_end;

  -- Monthly immutable ledger totals associated with expenses in the period
  SELECT
    COALESCE(SUM(CASE WHEN le.entry_type = 'CREDIT' THEN le.amount_paise ELSE 0 END), 0)::bigint,
    COALESCE(SUM(CASE WHEN le.entry_type = 'DEBIT' THEN le.amount_paise ELSE 0 END), 0)::bigint
  INTO v_total_credits, v_total_debits
  FROM public.ledger_entries le
  JOIN public.expenses e ON e.id = le.expense_id
  WHERE le.flat_id = p_flat_id
    AND e.flat_id = p_flat_id
    AND e.occurred_at >= v_month_start
    AND e.occurred_at < v_month_end;

  IF v_total_credits <> v_total_debits THEN
    RAISE EXCEPTION 'Ledger credits (%) and debits (%) do not balance for %',
      v_total_credits, v_total_debits, p_billing_month
      USING ERRCODE = 'P0001';
  END IF;

  -- Monthly settlements: COMPLETED by confirmed_at; PENDING/CANCELLED by initiated_at
  SELECT COALESCE(SUM(s.amount_paise), 0)::bigint
  INTO v_total_completed_settlement
  FROM public.settlements s
  WHERE s.flat_id = p_flat_id
    AND s.status = 'COMPLETED'
    AND s.confirmed_at >= v_month_start
    AND s.confirmed_at < v_month_end;

  SELECT
    COALESCE(SUM(CASE WHEN s.status = 'PENDING' THEN s.amount_paise ELSE 0 END), 0)::bigint,
    COALESCE(SUM(CASE WHEN s.status = 'CANCELLED' THEN s.amount_paise ELSE 0 END), 0)::bigint
  INTO v_total_pending_settlement, v_total_cancelled_settlement
  FROM public.settlements s
  WHERE s.flat_id = p_flat_id
    AND s.status IN ('PENDING', 'CANCELLED')
    AND s.initiated_at >= v_month_start
    AND s.initiated_at < v_month_end;

  IF v_existing.id IS NULL THEN
    INSERT INTO public.monthly_statements (
      flat_id,
      billing_month,
      period_start_at,
      period_end_at,
      status,
      generated_at,
      generated_by,
      total_expense_paise,
      total_credits_paise,
      total_debits_paise,
      total_completed_settlement_paise,
      total_pending_settlement_paise,
      total_cancelled_settlement_paise,
      closing_net_balance_paise
    )
    VALUES (
      p_flat_id,
      p_billing_month,
      v_month_start,
      v_month_end,
      'DRAFT',
      now(),
      v_uid,
      v_total_expense,
      v_total_credits,
      v_total_debits,
      v_total_completed_settlement,
      v_total_pending_settlement,
      v_total_cancelled_settlement,
      0
    )
    RETURNING * INTO v_statement;
  ELSE
    UPDATE public.monthly_statements
    SET
      period_start_at = v_month_start,
      period_end_at = v_month_end,
      generated_at = now(),
      generated_by = v_uid,
      total_expense_paise = v_total_expense,
      total_credits_paise = v_total_credits,
      total_debits_paise = v_total_debits,
      total_completed_settlement_paise = v_total_completed_settlement,
      total_pending_settlement_paise = v_total_pending_settlement,
      total_cancelled_settlement_paise = v_total_cancelled_settlement,
      closing_net_balance_paise = 0
    WHERE id = v_existing.id
    RETURNING * INTO v_statement;

    DELETE FROM public.monthly_statement_categories WHERE statement_id = v_statement.id;
    DELETE FROM public.monthly_statement_members WHERE statement_id = v_statement.id;
  END IF;

  -- Category breakdown snapshot
  INSERT INTO public.monthly_statement_categories (
    statement_id,
    flat_id,
    category,
    total_paise,
    expense_count
  )
  SELECT
    v_statement.id,
    p_flat_id,
    e.category,
    COALESCE(SUM(e.amount_paise), 0)::bigint,
    COUNT(*)::integer
  FROM public.expenses e
  WHERE e.flat_id = p_flat_id
    AND e.occurred_at >= v_month_start
    AND e.occurred_at < v_month_end
  GROUP BY e.category;

  -- Member summary snapshot:
  -- Monthly activity in [v_month_start, v_month_end) + closing outstanding as of v_month_end.
  INSERT INTO public.monthly_statement_members (
    statement_id,
    flat_id,
    member_id,
    total_paid_paise,
    total_share_paise,
    net_position_paise,
    settlement_paid_paise,
    settlement_received_paise,
    closing_outstanding_paise
  )
  WITH monthly_ledger AS (
    SELECT
      le.member_id,
      COALESCE(SUM(CASE WHEN le.entry_type = 'CREDIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS paid_paise,
      COALESCE(SUM(CASE WHEN le.entry_type = 'DEBIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS share_paise
    FROM public.ledger_entries le
    JOIN public.expenses e ON e.id = le.expense_id
    WHERE le.flat_id = p_flat_id
      AND e.flat_id = p_flat_id
      AND e.occurred_at >= v_month_start
      AND e.occurred_at < v_month_end
    GROUP BY le.member_id
  ),
  monthly_settlement_paid AS (
    SELECT
      s.from_member_id AS member_id,
      COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
    FROM public.settlements s
    WHERE s.flat_id = p_flat_id
      AND s.status = 'COMPLETED'
      AND s.confirmed_at >= v_month_start
      AND s.confirmed_at < v_month_end
    GROUP BY s.from_member_id
  ),
  monthly_settlement_received AS (
    SELECT
      s.to_member_id AS member_id,
      COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
    FROM public.settlements s
    WHERE s.flat_id = p_flat_id
      AND s.status = 'COMPLETED'
      AND s.confirmed_at >= v_month_start
      AND s.confirmed_at < v_month_end
    GROUP BY s.to_member_id
  ),
  closing_ledger AS (
    SELECT
      le.member_id,
      COALESCE(SUM(CASE WHEN le.entry_type = 'CREDIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS credit_paise,
      COALESCE(SUM(CASE WHEN le.entry_type = 'DEBIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS debit_paise
    FROM public.ledger_entries le
    JOIN public.expenses e ON e.id = le.expense_id
    WHERE le.flat_id = p_flat_id
      AND e.flat_id = p_flat_id
      AND e.occurred_at < v_month_end
    GROUP BY le.member_id
  ),
  closing_settlement_paid AS (
    SELECT
      s.from_member_id AS member_id,
      COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
    FROM public.settlements s
    WHERE s.flat_id = p_flat_id
      AND s.status = 'COMPLETED'
      AND s.confirmed_at < v_month_end
    GROUP BY s.from_member_id
  ),
  closing_settlement_received AS (
    SELECT
      s.to_member_id AS member_id,
      COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
    FROM public.settlements s
    WHERE s.flat_id = p_flat_id
      AND s.status = 'COMPLETED'
      AND s.confirmed_at < v_month_end
    GROUP BY s.to_member_id
  )
  SELECT
    v_statement.id,
    p_flat_id,
    fm.id,
    COALESCE(ml.paid_paise, 0)::bigint,
    COALESCE(ml.share_paise, 0)::bigint,
    (COALESCE(ml.paid_paise, 0) - COALESCE(ml.share_paise, 0))::bigint,
    COALESCE(msp.paid_paise, 0)::bigint,
    COALESCE(msr.received_paise, 0)::bigint,
    (
      (COALESCE(cl.credit_paise, 0) - COALESCE(cl.debit_paise, 0))
      + COALESCE(csp.paid_paise, 0)
      - COALESCE(csr.received_paise, 0)
    )::bigint
  FROM public.flat_members fm
  LEFT JOIN monthly_ledger ml ON ml.member_id = fm.id
  LEFT JOIN monthly_settlement_paid msp ON msp.member_id = fm.id
  LEFT JOIN monthly_settlement_received msr ON msr.member_id = fm.id
  LEFT JOIN closing_ledger cl ON cl.member_id = fm.id
  LEFT JOIN closing_settlement_paid csp ON csp.member_id = fm.id
  LEFT JOIN closing_settlement_received csr ON csr.member_id = fm.id
  WHERE fm.flat_id = p_flat_id
    AND fm.status = 'ACTIVE';

  SELECT COALESCE(SUM(msm.closing_outstanding_paise), 0)::bigint
  INTO v_closing_net
  FROM public.monthly_statement_members msm
  WHERE msm.statement_id = v_statement.id;

  UPDATE public.monthly_statements
  SET closing_net_balance_paise = v_closing_net
  WHERE id = v_statement.id
  RETURNING * INTO v_statement;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    p_flat_id,
    v_uid,
    'STATEMENT_GENERATED',
    'monthly_statement',
    v_statement.id,
    jsonb_build_object(
      'billing_month', v_statement.billing_month,
      'status', v_statement.status,
      'total_expense_paise', v_statement.total_expense_paise,
      'total_credits_paise', v_statement.total_credits_paise,
      'total_debits_paise', v_statement.total_debits_paise,
      'total_completed_settlement_paise', v_statement.total_completed_settlement_paise,
      'closing_net_balance_paise', v_statement.closing_net_balance_paise
    )
  );

  RETURN v_statement;
END;
$$;

REVOKE ALL ON FUNCTION public.generate_monthly_statement(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.generate_monthly_statement(uuid, text) TO authenticated;

-- ============================================================================
-- AUTHORITATIVE RPC: FINALIZE STATEMENT (OWNER/ADMIN ONLY)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.finalize_monthly_statement(
  p_statement_id uuid
)
RETURNS public.monthly_statements
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_stmt public.monthly_statements;
  v_updated public.monthly_statements;
  v_flat_status public.flat_status;
  v_cat_sum bigint;
  v_paid_sum bigint;
  v_share_sum bigint;
  v_settle_paid_sum bigint;
  v_settle_recv_sum bigint;
  v_closing_sum bigint;
  v_cross_flat_count integer;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_stmt
  FROM public.monthly_statements ms
  WHERE ms.id = p_statement_id
  FOR UPDATE;

  IF v_stmt.id IS NULL THEN
    RAISE EXCEPTION 'Monthly statement not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = v_stmt.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot finalize statements for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_flat_role(v_stmt.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can finalize monthly statements'
      USING ERRCODE = '42501';
  END IF;

  IF v_stmt.status = 'FINALIZED' THEN
    RAISE EXCEPTION 'Monthly statement is already finalized'
      USING ERRCODE = 'P0001';
  END IF;

  -- Internal consistency checks before locking snapshot
  IF v_stmt.total_credits_paise <> v_stmt.total_debits_paise THEN
    RAISE EXCEPTION 'Statement credits (%) and debits (%) do not reconcile',
      v_stmt.total_credits_paise, v_stmt.total_debits_paise
      USING ERRCODE = 'P0001';
  END IF;

  SELECT COALESCE(SUM(total_paise), 0)::bigint INTO v_cat_sum
  FROM public.monthly_statement_categories
  WHERE statement_id = v_stmt.id;

  IF v_cat_sum <> v_stmt.total_expense_paise THEN
    RAISE EXCEPTION 'Category totals (%) do not reconcile with total expenses (%)',
      v_cat_sum, v_stmt.total_expense_paise
      USING ERRCODE = 'P0001';
  END IF;

  SELECT
    COALESCE(SUM(total_paid_paise), 0)::bigint,
    COALESCE(SUM(total_share_paise), 0)::bigint,
    COALESCE(SUM(settlement_paid_paise), 0)::bigint,
    COALESCE(SUM(settlement_received_paise), 0)::bigint,
    COALESCE(SUM(closing_outstanding_paise), 0)::bigint
  INTO v_paid_sum, v_share_sum, v_settle_paid_sum, v_settle_recv_sum, v_closing_sum
  FROM public.monthly_statement_members
  WHERE statement_id = v_stmt.id;

  IF v_paid_sum <> v_stmt.total_credits_paise
     OR v_share_sum <> v_stmt.total_debits_paise THEN
    RAISE EXCEPTION 'Member paid/share totals do not reconcile with statement ledger totals'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_settle_paid_sum <> v_stmt.total_completed_settlement_paise
     OR v_settle_recv_sum <> v_stmt.total_completed_settlement_paise THEN
    RAISE EXCEPTION 'Member settlement totals do not reconcile with statement completed settlements'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_closing_sum <> v_stmt.closing_net_balance_paise THEN
    RAISE EXCEPTION 'Member closing balances do not reconcile with statement closing net balance'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT COUNT(*) INTO v_cross_flat_count
  FROM public.monthly_statement_members msm
  JOIN public.flat_members fm ON fm.id = msm.member_id
  WHERE msm.statement_id = v_stmt.id
    AND (msm.flat_id <> v_stmt.flat_id OR fm.flat_id <> v_stmt.flat_id);

  IF v_cross_flat_count > 0 THEN
    RAISE EXCEPTION 'Cross-flat member records detected in statement'
      USING ERRCODE = '42501';
  END IF;

  UPDATE public.monthly_statements
  SET
    status = 'FINALIZED',
    finalized_at = now(),
    finalized_by = v_uid
  WHERE id = v_stmt.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_updated.flat_id,
    v_uid,
    'STATEMENT_FINALIZED',
    'monthly_statement',
    v_updated.id,
    jsonb_build_object('status', v_stmt.status),
    jsonb_build_object(
      'billing_month', v_updated.billing_month,
      'status', v_updated.status,
      'finalized_at', v_updated.finalized_at,
      'total_expense_paise', v_updated.total_expense_paise,
      'total_completed_settlement_paise', v_updated.total_completed_settlement_paise,
      'closing_net_balance_paise', v_updated.closing_net_balance_paise
    )
  );

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.finalize_monthly_statement(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.finalize_monthly_statement(uuid) TO authenticated;
