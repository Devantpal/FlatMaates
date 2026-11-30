-- 028_automated_monthly_closing.sql
-- Phase 5.5: Automated Monthly Closing & Statement Generation.
-- Preserves existing Phase 5.1-5.4 immutable snapshot accounting, RLS, and
-- half-open UTC [period_start_at, period_end_at) boundaries.

CREATE TYPE public.monthly_closing_status AS ENUM (
  'FINALIZED',
  'FAILED'
);

CREATE TABLE public.monthly_closing_runs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  billing_month text NOT NULL CHECK (
    billing_month ~ '^\d{4}-(0[1-9]|1[0-2])$'
    AND substring(billing_month, 1, 4)::int BETWEEN 2000 AND 2100
  ),
  period_start_at timestamptz NOT NULL,
  period_end_at timestamptz NOT NULL,
  statement_id uuid NULL REFERENCES public.monthly_statements(id) ON DELETE RESTRICT,
  status public.monthly_closing_status NOT NULL,
  execution_context text NOT NULL CHECK (execution_context IN ('MANUAL', 'SCHEDULED')),
  attempt_count integer NOT NULL DEFAULT 1 CHECK (attempt_count >= 1),
  failure_reason text NULL CHECK (failure_reason IS NULL OR char_length(failure_reason) <= 400),
  triggered_by uuid NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  started_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_monthly_closing_runs_flat_month UNIQUE (flat_id, billing_month),
  CONSTRAINT chk_monthly_closing_runs_period CHECK (period_end_at > period_start_at)
);

CREATE INDEX idx_monthly_closing_runs_flat_month
  ON public.monthly_closing_runs(flat_id, billing_month DESC);

CREATE TRIGGER trg_monthly_closing_runs_updated_at
  BEFORE UPDATE ON public.monthly_closing_runs
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

REVOKE ALL ON public.monthly_closing_runs FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.monthly_closing_runs TO authenticated;

ALTER TABLE public.monthly_closing_runs ENABLE ROW LEVEL SECURITY;

-- Only active flat OWNER/ADMIN can read closing run diagnostics.
CREATE POLICY monthly_closing_runs_select
  ON public.monthly_closing_runs
  FOR SELECT
  TO authenticated
  USING (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
  );

-- ============================================================================
-- INTERNAL SERVER-SIDE CLOSING ENGINE (NOT CALLABLE DIRECTLY BY CLIENTS)
-- ============================================================================

CREATE OR REPLACE FUNCTION public._close_flat_month_internal(
  p_flat_id uuid,
  p_billing_month text,
  p_actor_user_id uuid,
  p_execution_context text,
  p_grace_interval interval DEFAULT interval '0 seconds'
)
RETURNS public.monthly_closing_runs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_flat public.flats;
  v_actor_id uuid;
  v_month_start timestamptz;
  v_month_end timestamptz;
  v_existing public.monthly_statements;
  v_stmt public.monthly_statements;
  v_run public.monthly_closing_runs;
  v_total_expense bigint := 0;
  v_total_credits bigint := 0;
  v_total_debits bigint := 0;
  v_total_completed_settlement bigint := 0;
  v_total_pending_settlement bigint := 0;
  v_total_cancelled_settlement bigint := 0;
  v_closing_net bigint := 0;
  v_cat_sum bigint := 0;
  v_paid_sum bigint := 0;
  v_share_sum bigint := 0;
  v_settle_paid_sum bigint := 0;
  v_settle_recv_sum bigint := 0;
  v_closing_sum bigint := 0;
BEGIN
  IF p_billing_month IS NULL
     OR p_billing_month !~ '^\d{4}-(0[1-9]|1[0-2])$'
     OR substring(p_billing_month, 1, 4)::int NOT BETWEEN 2000 AND 2100 THEN
    RAISE EXCEPTION 'Invalid billing_month format (expected YYYY-MM)'
      USING ERRCODE = '22023';
  END IF;

  IF p_execution_context NOT IN ('MANUAL', 'SCHEDULED') THEN
    RAISE EXCEPTION 'Invalid execution_context' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_flat
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat.id IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot close month for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  v_actor_id := COALESCE(p_actor_user_id, v_flat.created_by);
  v_month_start := to_date(p_billing_month || '-01', 'YYYY-MM-DD')::timestamp AT TIME ZONE 'UTC';
  v_month_end := v_month_start + interval '1 month';

  -- Eligibility check: month must be closed (now() >= period_end_at + grace)
  IF now() < (v_month_end + COALESCE(p_grace_interval, interval '0 seconds')) THEN
    RAISE EXCEPTION 'PERIOD_NOT_ELIGIBLE: Month % is still open and cannot be closed before %',
      p_billing_month, v_month_end
      USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    p_flat_id,
    v_actor_id,
    'MONTHLY_CLOSING_STARTED',
    'monthly_closing',
    p_flat_id,
    jsonb_build_object(
      'flat_id', p_flat_id,
      'billing_month', p_billing_month,
      'period_start_at', v_month_start,
      'period_end_at', v_month_end,
      'execution_context', p_execution_context
    )
  );

  SELECT * INTO v_existing
  FROM public.monthly_statements ms
  WHERE ms.flat_id = p_flat_id
    AND ms.billing_month = p_billing_month
  FOR UPDATE;

  -- Idempotency: already FINALIZED -> never regenerate or mutate
  IF v_existing.id IS NOT NULL AND v_existing.status = 'FINALIZED' THEN
    INSERT INTO public.monthly_closing_runs (
      flat_id, billing_month, period_start_at, period_end_at, statement_id,
      status, execution_context, attempt_count, failure_reason, triggered_by,
      started_at, completed_at
    )
    VALUES (
      p_flat_id, p_billing_month, v_month_start, v_month_end, v_existing.id,
      'FINALIZED', p_execution_context, 1, NULL, v_actor_id,
      now(), now()
    )
    ON CONFLICT (flat_id, billing_month) DO UPDATE
    SET
      statement_id = v_existing.id,
      status = 'FINALIZED',
      execution_context = EXCLUDED.execution_context,
      failure_reason = NULL,
      completed_at = now()
    RETURNING * INTO v_run;

    INSERT INTO public.audit_logs (
      flat_id, actor_user_id, action, entity_type, entity_id, after_data
    )
    VALUES (
      p_flat_id,
      v_actor_id,
      'MONTHLY_CLOSING_SKIPPED',
      'monthly_statement',
      v_existing.id,
      jsonb_build_object(
        'flat_id', p_flat_id,
        'statement_id', v_existing.id,
        'billing_month', p_billing_month,
        'period_start_at', v_month_start,
        'period_end_at', v_month_end,
        'execution_context', p_execution_context,
        'result', 'already_finalized'
      )
    );

    RETURN v_run;
  END IF;

  -- Subtransaction block for failure isolation
  BEGIN
    SELECT COALESCE(SUM(e.amount_paise), 0)::bigint
    INTO v_total_expense
    FROM public.expenses e
    WHERE e.flat_id = p_flat_id
      AND e.occurred_at >= v_month_start
      AND e.occurred_at < v_month_end;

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
      RAISE EXCEPTION 'Reconciliation failed: ledger credits (%) != debits (%)',
        v_total_credits, v_total_debits
        USING ERRCODE = 'P0001';
    END IF;

    IF v_total_expense > 0 AND v_total_credits <> v_total_expense THEN
      RAISE EXCEPTION 'Reconciliation failed: expense total (%) != ledger credits (%)',
        v_total_expense, v_total_credits
        USING ERRCODE = 'P0001';
    END IF;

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
        flat_id, billing_month, period_start_at, period_end_at, status,
        generated_at, generated_by, total_expense_paise, total_credits_paise,
        total_debits_paise, total_completed_settlement_paise,
        total_pending_settlement_paise, total_cancelled_settlement_paise,
        closing_net_balance_paise
      )
      VALUES (
        p_flat_id, p_billing_month, v_month_start, v_month_end, 'DRAFT',
        now(), v_actor_id, v_total_expense, v_total_credits,
        v_total_debits, v_total_completed_settlement,
        v_total_pending_settlement, v_total_cancelled_settlement, 0
      )
      RETURNING * INTO v_stmt;
    ELSE
      UPDATE public.monthly_statements
      SET
        period_start_at = v_month_start,
        period_end_at = v_month_end,
        generated_at = now(),
        generated_by = v_actor_id,
        total_expense_paise = v_total_expense,
        total_credits_paise = v_total_credits,
        total_debits_paise = v_total_debits,
        total_completed_settlement_paise = v_total_completed_settlement,
        total_pending_settlement_paise = v_total_pending_settlement,
        total_cancelled_settlement_paise = v_total_cancelled_settlement,
        closing_net_balance_paise = 0
      WHERE id = v_existing.id
      RETURNING * INTO v_stmt;

      DELETE FROM public.monthly_statement_categories WHERE statement_id = v_stmt.id;
      DELETE FROM public.monthly_statement_members WHERE statement_id = v_stmt.id;
    END IF;

    INSERT INTO public.monthly_statement_categories (
      statement_id, flat_id, category, total_paise, expense_count
    )
    SELECT
      v_stmt.id,
      p_flat_id,
      e.category,
      COALESCE(SUM(e.amount_paise), 0)::bigint,
      COUNT(*)::integer
    FROM public.expenses e
    WHERE e.flat_id = p_flat_id
      AND e.occurred_at >= v_month_start
      AND e.occurred_at < v_month_end
    GROUP BY e.category;

    INSERT INTO public.monthly_statement_members (
      statement_id, flat_id, member_id, total_paid_paise, total_share_paise,
      net_position_paise, settlement_paid_paise, settlement_received_paise,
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
      SELECT s.from_member_id AS member_id, COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
      FROM public.settlements s
      WHERE s.flat_id = p_flat_id
        AND s.status = 'COMPLETED'
        AND s.confirmed_at >= v_month_start
        AND s.confirmed_at < v_month_end
      GROUP BY s.from_member_id
    ),
    monthly_settlement_received AS (
      SELECT s.to_member_id AS member_id, COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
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
      SELECT s.from_member_id AS member_id, COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
      FROM public.settlements s
      WHERE s.flat_id = p_flat_id
        AND s.status = 'COMPLETED'
        AND s.confirmed_at < v_month_end
      GROUP BY s.from_member_id
    ),
    closing_settlement_received AS (
      SELECT s.to_member_id AS member_id, COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
      FROM public.settlements s
      WHERE s.flat_id = p_flat_id
        AND s.status = 'COMPLETED'
        AND s.confirmed_at < v_month_end
      GROUP BY s.to_member_id
    )
    SELECT
      v_stmt.id,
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
    WHERE msm.statement_id = v_stmt.id;

    UPDATE public.monthly_statements
    SET closing_net_balance_paise = v_closing_net
    WHERE id = v_stmt.id
    RETURNING * INTO v_stmt;

    INSERT INTO public.audit_logs (
      flat_id, actor_user_id, action, entity_type, entity_id, after_data
    )
    VALUES (
      p_flat_id,
      v_actor_id,
      'MONTHLY_CLOSING_GENERATED',
      'monthly_statement',
      v_stmt.id,
      jsonb_build_object(
        'flat_id', p_flat_id,
        'statement_id', v_stmt.id,
        'billing_month', p_billing_month,
        'period_start_at', v_month_start,
        'period_end_at', v_month_end,
        'execution_context', p_execution_context,
        'total_expense_paise', v_stmt.total_expense_paise
      )
    );

    -- Reconciliation checks before FINALIZED
    SELECT COALESCE(SUM(total_paise), 0)::bigint INTO v_cat_sum
    FROM public.monthly_statement_categories
    WHERE statement_id = v_stmt.id;

    IF v_cat_sum <> v_stmt.total_expense_paise THEN
      RAISE EXCEPTION 'Reconciliation failed: category sum (%) != expenses (%)',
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
      RAISE EXCEPTION 'Reconciliation failed: member paid/share totals mismatch'
        USING ERRCODE = 'P0001';
    END IF;

    IF v_settle_paid_sum <> v_stmt.total_completed_settlement_paise
       OR v_settle_recv_sum <> v_stmt.total_completed_settlement_paise THEN
      RAISE EXCEPTION 'Reconciliation failed: member settlement totals mismatch'
        USING ERRCODE = 'P0001';
    END IF;

    IF v_closing_sum <> 0 OR v_stmt.closing_net_balance_paise <> 0 THEN
      RAISE EXCEPTION 'Reconciliation failed: zero-sum closing balance violated (% != 0)',
        v_closing_sum
        USING ERRCODE = 'P0001';
    END IF;

    UPDATE public.monthly_statements
    SET
      status = 'FINALIZED',
      finalized_at = now(),
      finalized_by = v_actor_id
    WHERE id = v_stmt.id
    RETURNING * INTO v_stmt;

    INSERT INTO public.monthly_closing_runs (
      flat_id, billing_month, period_start_at, period_end_at, statement_id,
      status, execution_context, attempt_count, failure_reason, triggered_by,
      started_at, completed_at
    )
    VALUES (
      p_flat_id, p_billing_month, v_month_start, v_month_end, v_stmt.id,
      'FINALIZED', p_execution_context, 1, NULL, v_actor_id,
      now(), now()
    )
    ON CONFLICT (flat_id, billing_month) DO UPDATE
    SET
      statement_id = v_stmt.id,
      status = 'FINALIZED',
      execution_context = EXCLUDED.execution_context,
      attempt_count = public.monthly_closing_runs.attempt_count + 1,
      failure_reason = NULL,
      triggered_by = v_actor_id,
      completed_at = now()
    RETURNING * INTO v_run;

    INSERT INTO public.audit_logs (
      flat_id, actor_user_id, action, entity_type, entity_id, after_data
    )
    VALUES (
      p_flat_id,
      v_actor_id,
      'MONTHLY_CLOSING_FINALIZED',
      'monthly_statement',
      v_stmt.id,
      jsonb_build_object(
        'flat_id', p_flat_id,
        'statement_id', v_stmt.id,
        'billing_month', p_billing_month,
        'period_start_at', v_month_start,
        'period_end_at', v_month_end,
        'execution_context', p_execution_context,
        'result', 'finalized',
        'total_expense_paise', v_stmt.total_expense_paise
      )
    );

    RETURN v_run;
  EXCEPTION WHEN OTHERS THEN
    INSERT INTO public.monthly_closing_runs (
      flat_id, billing_month, period_start_at, period_end_at, statement_id,
      status, execution_context, attempt_count, failure_reason, triggered_by,
      started_at, completed_at
    )
    VALUES (
      p_flat_id, p_billing_month, v_month_start, v_month_end, v_existing.id,
      'FAILED', p_execution_context, 1, left(SQLERRM, 400), v_actor_id,
      now(), now()
    )
    ON CONFLICT (flat_id, billing_month) DO UPDATE
    SET
      status = 'FAILED',
      execution_context = EXCLUDED.execution_context,
      attempt_count = public.monthly_closing_runs.attempt_count + 1,
      failure_reason = left(SQLERRM, 400),
      triggered_by = v_actor_id,
      completed_at = now()
    RETURNING * INTO v_run;

    INSERT INTO public.audit_logs (
      flat_id, actor_user_id, action, entity_type, entity_id, after_data
    )
    VALUES (
      p_flat_id,
      v_actor_id,
      'MONTHLY_CLOSING_FAILED',
      'monthly_closing',
      p_flat_id,
      jsonb_build_object(
        'flat_id', p_flat_id,
        'statement_id', v_existing.id,
        'billing_month', p_billing_month,
        'period_start_at', v_month_start,
        'period_end_at', v_month_end,
        'execution_context', p_execution_context,
        'result', 'failed',
        'failure_reason', left(SQLERRM, 240)
      )
    );

    RETURN v_run;
  END;
END;
$$;

REVOKE ALL ON FUNCTION public._close_flat_month_internal(
  uuid, text, uuid, text, interval
) FROM PUBLIC, anon, authenticated;

-- ============================================================================
-- MANUAL OWNER/ADMIN CLOSING RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.close_flat_month(
  p_flat_id uuid,
  p_billing_month text
)
RETURNS public.monthly_closing_runs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_flat_status public.flat_status;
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
    RAISE EXCEPTION 'Cannot close month for an archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_flat_role(p_flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can trigger monthly closing'
      USING ERRCODE = '42501';
  END IF;

  RETURN public._close_flat_month_internal(
    p_flat_id,
    p_billing_month,
    v_uid,
    'MANUAL',
    interval '0 seconds'
  );
END;
$$;

REVOKE ALL ON FUNCTION public.close_flat_month(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.close_flat_month(uuid, text) TO authenticated;

-- ============================================================================
-- SERVER-SIDE SCHEDULED BATCH CLOSING (NOT CALLABLE BY CLIENTS)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.run_automated_monthly_closing(
  p_billing_month text DEFAULT NULL,
  p_grace_interval interval DEFAULT interval '0 seconds'
)
RETURNS TABLE(
  flat_id uuid,
  billing_month text,
  status public.monthly_closing_status,
  statement_id uuid,
  failure_reason text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_target_month text;
  v_flat record;
  v_run public.monthly_closing_runs;
BEGIN
  v_target_month := COALESCE(
    NULLIF(trim(p_billing_month), ''),
    to_char((date_trunc('month', now() AT TIME ZONE 'UTC') - interval '1 month'), 'YYYY-MM')
  );

  FOR v_flat IN
    SELECT f.id, f.created_by
    FROM public.flats f
    WHERE f.status = 'ACTIVE'
    ORDER BY f.created_at ASC, f.id ASC
  LOOP
    v_run := public._close_flat_month_internal(
      v_flat.id,
      v_target_month,
      v_flat.created_by,
      'SCHEDULED',
      p_grace_interval
    );

    flat_id := v_run.flat_id;
    billing_month := v_run.billing_month;
    status := v_run.status;
    statement_id := v_run.statement_id;
    failure_reason := v_run.failure_reason;
    RETURN NEXT;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.run_automated_monthly_closing(text, interval) FROM PUBLIC, anon, authenticated;

-- Register pg_cron schedule on the 1st of every month at 00:05 UTC if pg_cron is enabled.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule(
      'flatmaates-automated-monthly-closing',
      '5 0 1 * *',
      $cron$SELECT public.run_automated_monthly_closing();$cron$
    );
  END IF;
END $$;
