-- 033_scheduled_automation.sql
-- Phase 8.3: Scheduled Reminders & Automation Foundation.
-- Server-side, idempotent, preference-respecting, tenant-isolated reminder
-- orchestration. Never mutates financial accounting state.

ALTER TYPE public.notification_event_type ADD VALUE IF NOT EXISTS 'BILL_DUE_REMINDER';
ALTER TYPE public.notification_event_type ADD VALUE IF NOT EXISTS 'BILL_OVERDUE_REMINDER';
ALTER TYPE public.notification_event_type ADD VALUE IF NOT EXISTS 'SETTLEMENT_REMINDER';
ALTER TYPE public.notification_event_type ADD VALUE IF NOT EXISTS 'PERSONAL_REPAYMENT_REMINDER';
ALTER TYPE public.notification_event_type ADD VALUE IF NOT EXISTS 'MONTHLY_STATEMENT_READY';

-- ============================================================================
-- AUTOMATION RUN LEDGER
-- ============================================================================

CREATE TYPE public.automation_run_status AS ENUM (
  'RUNNING',
  'COMPLETED',
  'FAILED',
  'PARTIAL'
);

CREATE TABLE public.automation_runs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_type text NOT NULL CHECK (char_length(trim(job_type)) BETWEEN 1 AND 64),
  execution_window text NOT NULL CHECK (char_length(trim(execution_window)) BETWEEN 1 AND 64),
  started_at timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz NULL,
  status public.automation_run_status NOT NULL DEFAULT 'RUNNING',
  items_processed integer NOT NULL DEFAULT 0 CHECK (items_processed >= 0),
  notifications_created integer NOT NULL DEFAULT 0 CHECK (notifications_created >= 0),
  error_message text NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_automation_runs_job_window UNIQUE (job_type, execution_window)
);

CREATE INDEX idx_automation_runs_job_started
  ON public.automation_runs(job_type, started_at DESC);

REVOKE ALL ON public.automation_runs FROM PUBLIC, anon, authenticated;
ALTER TABLE public.automation_runs ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- EXTEND _emit_notification TO SUPPORT EXPLICIT WINDOWED DEDUP KEYS
-- ============================================================================

CREATE OR REPLACE FUNCTION public._emit_notification(
  p_user_id uuid,
  p_flat_id uuid,
  p_event_type public.notification_event_type,
  p_title text,
  p_body text,
  p_entity_type text,
  p_entity_id uuid,
  p_dedup_key text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_prefs public.notification_preferences;
  v_enabled boolean := true;
  v_dedup_key text;
  v_id uuid;
BEGIN
  IF p_user_id IS NULL OR p_entity_id IS NULL THEN
    RETURN NULL;
  END IF;

  -- Verify user is an ACTIVE member of p_flat_id when flat-scoped
  IF p_flat_id IS NOT NULL AND NOT EXISTS (
    SELECT 1
    FROM public.flat_members fm
    JOIN public.flats f ON f.id = fm.flat_id
    WHERE fm.flat_id = p_flat_id
      AND fm.user_id = p_user_id
      AND fm.status = 'ACTIVE'
      AND f.status = 'ACTIVE'
  ) THEN
    RETURN NULL;
  END IF;

  SELECT * INTO v_prefs
  FROM public.notification_preferences np
  WHERE np.user_id = p_user_id;

  IF v_prefs.user_id IS NOT NULL THEN
    v_enabled := CASE
      WHEN p_event_type IN (
        'EXPENSE_CREATED',
        'EXPENSE_APPROVAL_REQUIRED',
        'EXPENSE_APPROVED',
        'EXPENSE_REJECTED',
        'BILL_DUE_REMINDER',
        'BILL_OVERDUE_REMINDER'
      ) THEN v_prefs.expense_notifications
      WHEN p_event_type IN (
        'SETTLEMENT_CREATED',
        'SETTLEMENT_UPDATED',
        'SETTLEMENT_COMPLETED',
        'SETTLEMENT_REMINDER'
      ) THEN v_prefs.settlement_notifications
      WHEN p_event_type = 'PERSONAL_TRANSACTION_CREATED'
        THEN v_prefs.personal_transaction_notifications
      WHEN p_event_type IN (
        'PERSONAL_REPAYMENT_CREATED',
        'PERSONAL_REPAYMENT_CANCELLED',
        'PERSONAL_OUTSTANDING_CHANGED',
        'PERSONAL_REPAYMENT_REMINDER'
      ) THEN v_prefs.personal_repayment_notifications
      WHEN p_event_type IN (
        'STATEMENT_GENERATED',
        'STATEMENT_FINALIZED',
        'STATEMENT_READY_TO_SHARE',
        'STATEMENT_EMAIL_SENT',
        'STATEMENT_EMAIL_FAILED',
        'MONTHLY_STATEMENT_READY'
      ) THEN v_prefs.statement_notifications
      ELSE true
    END;
  END IF;

  IF NOT v_enabled THEN
    RETURN NULL;
  END IF;

  v_dedup_key := COALESCE(
    NULLIF(trim(p_dedup_key), ''),
    p_event_type::text || ':' || p_entity_id::text || ':' || p_user_id::text
  );

  INSERT INTO public.notifications (
    user_id,
    flat_id,
    event_type,
    title,
    body,
    entity_type,
    entity_id,
    status,
    dedup_key
  )
  VALUES (
    p_user_id,
    p_flat_id,
    p_event_type,
    trim(p_title),
    trim(p_body),
    trim(p_entity_type),
    p_entity_id,
    'UNREAD',
    v_dedup_key
  )
  ON CONFLICT (dedup_key) DO NOTHING
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

REVOKE ALL ON FUNCTION public._emit_notification(
  uuid, uuid, public.notification_event_type, text, text, text, uuid, text
) FROM PUBLIC, anon, authenticated;

-- ============================================================================
-- INDIVIDUAL REMINDER JOBS (SERVER-ONLY, UTC-BASED, FAILURE-ISOLATED)
-- ============================================================================

CREATE OR REPLACE FUNCTION public._run_bill_due_reminders(
  p_as_of_utc timestamptz DEFAULT now(),
  p_days_before integer DEFAULT 3
)
RETURNS TABLE(items_processed integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_today_utc date := (p_as_of_utc AT TIME ZONE 'UTC')::date;
  v_bill record;
  v_member record;
  v_items integer := 0;
  v_created integer := 0;
  v_nid uuid;
BEGIN
  IF p_days_before IS NULL OR p_days_before < 1 OR p_days_before > 30 THEN
    RAISE EXCEPTION 'p_days_before must be between 1 and 30' USING ERRCODE = '22023';
  END IF;

  FOR v_bill IN
    SELECT bi.id, bi.flat_id, bi.due_date, bi.expected_amount_paise, rb.name AS bill_name
    FROM public.bill_instances bi
    JOIN public.recurring_bills rb ON rb.id = bi.recurring_bill_id
    JOIN public.flats f ON f.id = bi.flat_id
    WHERE bi.status = 'PENDING'
      AND rb.is_active = true
      AND f.status = 'ACTIVE'
      AND bi.due_date >= v_today_utc
      AND bi.due_date <= (v_today_utc + p_days_before)
  LOOP
    v_items := v_items + 1;
    FOR v_member IN
      SELECT fm.user_id
      FROM public.flat_members fm
      WHERE fm.flat_id = v_bill.flat_id
        AND fm.status = 'ACTIVE'
    LOOP
      v_nid := public._emit_notification(
        v_member.user_id,
        v_bill.flat_id,
        'BILL_DUE_REMINDER',
        'Upcoming bill due',
        v_bill.bill_name || ' is due on ' || to_char(v_bill.due_date, 'YYYY-MM-DD') || '.',
        'bill_instance',
        v_bill.id,
        'BILL_DUE:' || v_bill.id::text || ':D' || p_days_before::text || ':' || v_member.user_id::text
      );
      IF v_nid IS NOT NULL THEN
        v_created := v_created + 1;
      END IF;
    END LOOP;
  END LOOP;

  RETURN QUERY SELECT v_items, v_created;
END;
$$;

REVOKE ALL ON FUNCTION public._run_bill_due_reminders(timestamptz, integer)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public._run_bill_overdue_reminders(
  p_as_of_utc timestamptz DEFAULT now()
)
RETURNS TABLE(items_processed integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_today_utc date := (p_as_of_utc AT TIME ZONE 'UTC')::date;
  v_bill record;
  v_member record;
  v_items integer := 0;
  v_created integer := 0;
  v_nid uuid;
BEGIN
  FOR v_bill IN
    SELECT bi.id, bi.flat_id, bi.due_date, rb.name AS bill_name
    FROM public.bill_instances bi
    JOIN public.recurring_bills rb ON rb.id = bi.recurring_bill_id
    JOIN public.flats f ON f.id = bi.flat_id
    WHERE bi.status IN ('PENDING', 'OVERDUE')
      AND rb.is_active = true
      AND f.status = 'ACTIVE'
      AND bi.due_date < v_today_utc
  LOOP
    v_items := v_items + 1;
    FOR v_member IN
      SELECT fm.user_id
      FROM public.flat_members fm
      WHERE fm.flat_id = v_bill.flat_id
        AND fm.status = 'ACTIVE'
    LOOP
      v_nid := public._emit_notification(
        v_member.user_id,
        v_bill.flat_id,
        'BILL_OVERDUE_REMINDER',
        'Overdue bill reminder',
        v_bill.bill_name || ' was due on ' || to_char(v_bill.due_date, 'YYYY-MM-DD') || '.',
        'bill_instance',
        v_bill.id,
        'BILL_OVERDUE:' || v_bill.id::text || ':OVERDUE:' || v_member.user_id::text
      );
      IF v_nid IS NOT NULL THEN
        v_created := v_created + 1;
      END IF;
    END LOOP;
  END LOOP;

  RETURN QUERY SELECT v_items, v_created;
END;
$$;

REVOKE ALL ON FUNCTION public._run_bill_overdue_reminders(timestamptz)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public._run_settlement_reminders(
  p_as_of_utc timestamptz DEFAULT now(),
  p_cadence_days integer DEFAULT 7
)
RETURNS TABLE(items_processed integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_rec record;
  v_bucket integer;
  v_amount_inr text;
  v_items integer := 0;
  v_created integer := 0;
  v_nid uuid;
BEGIN
  IF p_cadence_days IS NULL OR p_cadence_days < 1 OR p_cadence_days > 30 THEN
    RAISE EXCEPTION 'p_cadence_days must be between 1 and 30' USING ERRCODE = '22023';
  END IF;

  FOR v_rec IN
    SELECT
      s.id,
      s.flat_id,
      s.amount_paise,
      s.initiated_at,
      fm_from.user_id AS from_user_id,
      fm_to.user_id AS to_user_id
    FROM public.settlements s
    JOIN public.flats f ON f.id = s.flat_id
    JOIN public.flat_members fm_from
      ON fm_from.id = s.from_member_id AND fm_from.status = 'ACTIVE'
    JOIN public.flat_members fm_to
      ON fm_to.id = s.to_member_id AND fm_to.status = 'ACTIVE'
    WHERE s.status = 'PENDING'
      AND f.status = 'ACTIVE'
      AND s.initiated_at <= (p_as_of_utc - interval '1 day')
  LOOP
    v_items := v_items + 1;
    -- Bounded cadence: initial (B0) + up to 3 periodic reminders (B1..B3)
    v_bucket := LEAST(
      3,
      GREATEST(
        0,
        floor(extract(epoch FROM (p_as_of_utc - v_rec.initiated_at)) / (p_cadence_days * 86400.0))::integer
      )
    );
    v_amount_inr := '₹' || trim(to_char(v_rec.amount_paise / 100.0, 'FM999999999990.00'));

    v_nid := public._emit_notification(
      v_rec.to_user_id,
      v_rec.flat_id,
      'SETTLEMENT_REMINDER',
      'Pending settlement reminder',
      v_amount_inr || ' settlement is awaiting confirmation.',
      'settlement',
      v_rec.id,
      'SETTLEMENT_REMINDER:' || v_rec.id::text || ':B' || v_bucket::text || ':' || v_rec.to_user_id::text
    );
    IF v_nid IS NOT NULL THEN
      v_created := v_created + 1;
    END IF;
  END LOOP;

  RETURN QUERY SELECT v_items, v_created;
END;
$$;

REVOKE ALL ON FUNCTION public._run_settlement_reminders(timestamptz, integer)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public._run_personal_repayment_reminders(
  p_as_of_utc timestamptz DEFAULT now(),
  p_cadence_days integer DEFAULT 7
)
RETURNS TABLE(items_processed integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_today_utc date := (p_as_of_utc AT TIME ZONE 'UTC')::date;
  v_bucket integer;
  v_rec record;
  v_amount_inr text;
  v_items integer := 0;
  v_created integer := 0;
  v_nid uuid;
BEGIN
  IF p_cadence_days IS NULL OR p_cadence_days < 1 OR p_cadence_days > 30 THEN
    RAISE EXCEPTION 'p_cadence_days must be between 1 and 30' USING ERRCODE = '22023';
  END IF;

  v_bucket := GREATEST(0, (v_today_utc - DATE '2026-01-01') / p_cadence_days);

  FOR v_rec IN
    SELECT
      pob.flat_id,
      pob.debtor_member_id,
      pob.creditor_member_id,
      pob.outstanding_paise,
      fm_debtor.user_id AS debtor_user_id,
      COALESCE(NULLIF(trim(u_creditor.full_name), ''), 'a flatmate') AS creditor_name
    FROM public.personal_outstanding_balances pob
    JOIN public.flats f ON f.id = pob.flat_id AND f.status = 'ACTIVE'
    JOIN public.flat_members fm_debtor
      ON fm_debtor.id = pob.debtor_member_id AND fm_debtor.status = 'ACTIVE'
    JOIN public.flat_members fm_creditor
      ON fm_creditor.id = pob.creditor_member_id AND fm_creditor.status = 'ACTIVE'
    JOIN public.users u_creditor ON u_creditor.id = fm_creditor.user_id
    WHERE pob.outstanding_paise > 0
  LOOP
    v_items := v_items + 1;
    v_amount_inr := '₹' || trim(to_char(v_rec.outstanding_paise / 100.0, 'FM999999999990.00'));

    -- Only notify the debtor (never invert perspective to the creditor)
    v_nid := public._emit_notification(
      v_rec.debtor_user_id,
      v_rec.flat_id,
      'PERSONAL_REPAYMENT_REMINDER',
      'Personal repayment reminder',
      'You owe ' || v_rec.creditor_name || ' ' || v_amount_inr || '.',
      'personal_repayment',
      v_rec.creditor_member_id,
      'PERSONAL_REPAYMENT_REMINDER:' || v_rec.flat_id::text || ':' ||
        v_rec.debtor_member_id::text || ':' || v_rec.creditor_member_id::text ||
        ':W' || v_bucket::text || ':' || v_rec.debtor_user_id::text
    );
    IF v_nid IS NOT NULL THEN
      v_created := v_created + 1;
    END IF;
  END LOOP;

  RETURN QUERY SELECT v_items, v_created;
END;
$$;

REVOKE ALL ON FUNCTION public._run_personal_repayment_reminders(timestamptz, integer)
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public._run_monthly_statement_reminders(
  p_as_of_utc timestamptz DEFAULT now()
)
RETURNS TABLE(items_processed integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_stmt record;
  v_member record;
  v_items integer := 0;
  v_created integer := 0;
  v_nid uuid;
BEGIN
  FOR v_stmt IN
    SELECT ms.id, ms.flat_id, ms.billing_month
    FROM public.monthly_statements ms
    JOIN public.flats f ON f.id = ms.flat_id
    WHERE ms.status = 'FINALIZED'
      AND f.status = 'ACTIVE'
  LOOP
    v_items := v_items + 1;
    FOR v_member IN
      SELECT fm.user_id
      FROM public.flat_members fm
      WHERE fm.flat_id = v_stmt.flat_id
        AND fm.status = 'ACTIVE'
    LOOP
      v_nid := public._emit_notification(
        v_member.user_id,
        v_stmt.flat_id,
        'MONTHLY_STATEMENT_READY',
        'Monthly statement is ready',
        'Statement for ' || v_stmt.billing_month || ' is ready to view and share.',
        'monthly_statement',
        v_stmt.id,
        'MONTHLY_STATEMENT_READY:' || v_stmt.id::text || ':' || v_member.user_id::text
      );
      IF v_nid IS NOT NULL THEN
        v_created := v_created + 1;
      END IF;
    END LOOP;
  END LOOP;

  RETURN QUERY SELECT v_items, v_created;
END;
$$;

REVOKE ALL ON FUNCTION public._run_monthly_statement_reminders(timestamptz)
  FROM PUBLIC, anon, authenticated;

-- ============================================================================
-- MASTER SCHEDULED AUTOMATION ORCHESTRATOR (SERVER-ONLY)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.run_scheduled_automation(
  p_as_of_utc timestamptz DEFAULT now(),
  p_bill_days_before integer DEFAULT 3,
  p_cadence_days integer DEFAULT 7
)
RETURNS public.automation_runs
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_window text;
  v_run public.automation_runs;
  v_items integer := 0;
  v_created integer := 0;
  v_failures integer := 0;
  v_r_items integer;
  v_r_created integer;
  v_err text := '';
BEGIN
  IF p_as_of_utc IS NULL THEN
    RAISE EXCEPTION 'p_as_of_utc is required' USING ERRCODE = '22023';
  END IF;
  IF p_bill_days_before IS NULL OR p_bill_days_before < 1 OR p_bill_days_before > 30 THEN
    RAISE EXCEPTION 'p_bill_days_before must be between 1 and 30' USING ERRCODE = '22023';
  END IF;
  IF p_cadence_days IS NULL OR p_cadence_days < 1 OR p_cadence_days > 30 THEN
    RAISE EXCEPTION 'p_cadence_days must be between 1 and 30' USING ERRCODE = '22023';
  END IF;

  v_window := to_char(p_as_of_utc AT TIME ZONE 'UTC', 'YYYY-MM-DD');

  -- Concurrency safety across overlapping invocations for the same UTC day window
  PERFORM pg_advisory_xact_lock(
    hashtextextended('run_scheduled_automation:' || v_window, 0)
  );

  SELECT * INTO v_run
  FROM public.automation_runs ar
  WHERE ar.job_type = 'SCHEDULED_REMINDERS'
    AND ar.execution_window = v_window;

  IF v_run.id IS NOT NULL AND v_run.status = 'COMPLETED' THEN
    RETURN v_run;
  END IF;

  INSERT INTO public.automation_runs (job_type, execution_window, status)
  VALUES ('SCHEDULED_REMINDERS', v_window, 'RUNNING')
  ON CONFLICT (job_type, execution_window) DO UPDATE
    SET status = 'RUNNING',
        started_at = now(),
        completed_at = NULL,
        error_message = NULL
  RETURNING * INTO v_run;

  -- 1. Upcoming bill due reminders
  BEGIN
    SELECT items_processed, notifications_created
    INTO v_r_items, v_r_created
    FROM public._run_bill_due_reminders(p_as_of_utc, p_bill_days_before);
    v_items := v_items + v_r_items;
    v_created := v_created + v_r_created;
  EXCEPTION WHEN OTHERS THEN
    v_failures := v_failures + 1;
    v_err := v_err || 'bill_due_failed; ';
  END;

  -- 2. Overdue bill reminders
  BEGIN
    SELECT items_processed, notifications_created
    INTO v_r_items, v_r_created
    FROM public._run_bill_overdue_reminders(p_as_of_utc);
    v_items := v_items + v_r_items;
    v_created := v_created + v_r_created;
  EXCEPTION WHEN OTHERS THEN
    v_failures := v_failures + 1;
    v_err := v_err || 'bill_overdue_failed; ';
  END;

  -- 3. Settlement reminders
  BEGIN
    SELECT items_processed, notifications_created
    INTO v_r_items, v_r_created
    FROM public._run_settlement_reminders(p_as_of_utc, p_cadence_days);
    v_items := v_items + v_r_items;
    v_created := v_created + v_r_created;
  EXCEPTION WHEN OTHERS THEN
    v_failures := v_failures + 1;
    v_err := v_err || 'settlement_failed; ';
  END;

  -- 4. Personal repayment reminders
  BEGIN
    SELECT items_processed, notifications_created
    INTO v_r_items, v_r_created
    FROM public._run_personal_repayment_reminders(p_as_of_utc, p_cadence_days);
    v_items := v_items + v_r_items;
    v_created := v_created + v_r_created;
  EXCEPTION WHEN OTHERS THEN
    v_failures := v_failures + 1;
    v_err := v_err || 'personal_repayment_failed; ';
  END;

  -- 5. Monthly statement ready reminders
  BEGIN
    SELECT items_processed, notifications_created
    INTO v_r_items, v_r_created
    FROM public._run_monthly_statement_reminders(p_as_of_utc);
    v_items := v_items + v_r_items;
    v_created := v_created + v_r_created;
  EXCEPTION WHEN OTHERS THEN
    v_failures := v_failures + 1;
    v_err := v_err || 'statement_failed; ';
  END;

  UPDATE public.automation_runs
  SET completed_at = now(),
      status = CASE
        WHEN v_failures = 0 THEN 'COMPLETED'::public.automation_run_status
        WHEN v_failures = 5 THEN 'FAILED'::public.automation_run_status
        ELSE 'PARTIAL'::public.automation_run_status
      END,
      items_processed = v_items,
      notifications_created = v_created,
      error_message = NULLIF(trim(v_err), '')
  WHERE id = v_run.id
  RETURNING * INTO v_run;

  RETURN v_run;
END;
$$;

REVOKE ALL ON FUNCTION public.run_scheduled_automation(timestamptz, integer, integer)
  FROM PUBLIC, anon, authenticated;
