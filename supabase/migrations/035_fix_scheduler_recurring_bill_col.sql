-- 035_fix_scheduler_recurring_bill_col.sql
-- Use recurring_bills.active (not is_active) in scheduled bill reminder jobs.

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
      AND rb.active = true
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
      AND rb.active = true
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
