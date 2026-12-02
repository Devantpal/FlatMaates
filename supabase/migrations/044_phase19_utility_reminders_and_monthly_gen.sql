-- ============================================================================
-- Migration 044: Phase 19 Utility Bill Reminders & Monthly Bill Generation
-- ============================================================================

-- 1. Add configurable reminder_days_before to recurring_bills
ALTER TABLE public.recurring_bills
  ADD COLUMN IF NOT EXISTS reminder_days_before smallint NOT NULL DEFAULT 3
    CHECK (reminder_days_before BETWEEN 0 AND 30);

-- 2. Idempotent, concurrency-safe monthly pending bill instance generator
CREATE OR REPLACE FUNCTION public._generate_monthly_bill_instances(
  p_target_month date DEFAULT (date_trunc('month', now() AT TIME ZONE 'UTC'))::date,
  p_flat_id uuid DEFAULT NULL
)
RETURNS TABLE(bills_generated integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_month date := date_trunc('month', COALESCE(p_target_month, (now() AT TIME ZONE 'UTC')::date))::date;
  v_last_day integer := EXTRACT(DAY FROM (v_month + INTERVAL '1 month - 1 day'))::integer;
  v_year integer := EXTRACT(YEAR FROM v_month)::integer;
  v_mon integer := EXTRACT(MONTH FROM v_month)::integer;
  v_rb record;
  v_due_date date;
  v_inserted_id uuid;
  v_member record;
  v_nid uuid;
  v_bills integer := 0;
  v_notifs integer := 0;
BEGIN
  FOR v_rb IN
    SELECT rb.id, rb.flat_id, rb.name, rb.expected_amount_paise, rb.due_day, rb.created_by
    FROM public.recurring_bills rb
    JOIN public.flats f ON f.id = rb.flat_id
    WHERE rb.active = true
      AND f.status = 'ACTIVE'
      AND (p_flat_id IS NULL OR rb.flat_id = p_flat_id)
  LOOP
    v_due_date := make_date(v_year, v_mon, LEAST(v_rb.due_day::integer, v_last_day));
    v_inserted_id := NULL;

    INSERT INTO public.bill_instances (
      flat_id,
      recurring_bill_id,
      billing_month,
      expected_amount_paise,
      due_date,
      status,
      created_by
    )
    VALUES (
      v_rb.flat_id,
      v_rb.id,
      v_month,
      v_rb.expected_amount_paise,
      v_due_date,
      'PENDING',
      v_rb.created_by
    )
    ON CONFLICT (recurring_bill_id, billing_month) DO NOTHING
    RETURNING id INTO v_inserted_id;

    IF v_inserted_id IS NOT NULL THEN
      v_bills := v_bills + 1;
      FOR v_member IN
        SELECT fm.user_id
        FROM public.flat_members fm
        WHERE fm.flat_id = v_rb.flat_id
          AND fm.status = 'ACTIVE'
          AND fm.role IN ('OWNER', 'ADMIN')
      LOOP
        v_nid := public._emit_notification(
          v_member.user_id,
          v_rb.flat_id,
          'BILL_DUE_REMINDER',
          'Monthly utility bill pending',
          v_rb.name || ' (' || to_char(v_month, 'YYYY-MM') || ') is ready for review & approval.',
          'bill_instance',
          v_inserted_id,
          'MONTHLY_BILL_GEN:' || v_inserted_id::text || ':' || v_member.user_id::text
        );
        IF v_nid IS NOT NULL THEN
          v_notifs := v_notifs + 1;
        END IF;
      END LOOP;
    END IF;
  END LOOP;

  RETURN QUERY SELECT v_bills, v_notifs;
END;
$$;

REVOKE ALL ON FUNCTION public._generate_monthly_bill_instances(date, uuid)
  FROM PUBLIC, anon, authenticated;

-- 3. Tenant-isolated OWNER/ADMIN RPC to trigger monthly pending bill generation
CREATE OR REPLACE FUNCTION public.generate_flat_monthly_bills(
  p_flat_id uuid,
  p_target_month date DEFAULT (date_trunc('month', now() AT TIME ZONE 'UTC'))::date
)
RETURNS TABLE(bills_generated integer, notifications_created integer)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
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
    ARRAY['OWNER', 'ADMIN']::public.flat_role[]
  ) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can generate monthly bills' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT * FROM public._generate_monthly_bill_instances(p_target_month, p_flat_id);
END;
$$;

REVOKE ALL ON FUNCTION public.generate_flat_monthly_bills(uuid, date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.generate_flat_monthly_bills(uuid, date) TO authenticated;

-- 4. Update _run_bill_due_reminders to honor per-utility reminder_days_before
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
  v_days_left integer;
  v_msg text;
BEGIN
  IF p_days_before IS NULL OR p_days_before < 0 OR p_days_before > 30 THEN
    RAISE EXCEPTION 'p_days_before must be between 0 and 30' USING ERRCODE = '22023';
  END IF;

  FOR v_bill IN
    SELECT
      bi.id,
      bi.flat_id,
      bi.due_date,
      bi.expected_amount_paise,
      rb.name AS bill_name,
      COALESCE(rb.reminder_days_before, p_days_before) AS effective_days_before
    FROM public.bill_instances bi
    JOIN public.recurring_bills rb ON rb.id = bi.recurring_bill_id
    JOIN public.flats f ON f.id = bi.flat_id
    WHERE bi.status = 'PENDING'
      AND rb.active = true
      AND f.status = 'ACTIVE'
      AND bi.due_date >= v_today_utc
      AND bi.due_date <= (v_today_utc + COALESCE(rb.reminder_days_before, p_days_before)::integer)
  LOOP
    v_items := v_items + 1;
    v_days_left := (v_bill.due_date - v_today_utc);
    v_msg := CASE
      WHEN v_days_left = 0 THEN v_bill.bill_name || ' due today.'
      WHEN v_days_left = 1 THEN v_bill.bill_name || ' due in 1 day.'
      ELSE v_bill.bill_name || ' due in ' || v_days_left::text || ' days.'
    END;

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
        CASE WHEN v_days_left = 0 THEN 'Utility bill due today' ELSE 'Upcoming utility bill' END,
        v_msg,
        'bill_instance',
        v_bill.id,
        'BILL_DUE:' || v_bill.id::text || ':D' || v_days_left::text || ':' || v_member.user_id::text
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

-- 5. Register idempotent daily pg_cron job for monthly pending bill generation (if pg_cron exists)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule(
      'flatmaates_monthly_bill_generation',
      '5 0 1 * *',
      $cron$SELECT public._generate_monthly_bill_instances();$cron$
    );
  END IF;
EXCEPTION WHEN OTHERS THEN
  NULL;
END $$;
