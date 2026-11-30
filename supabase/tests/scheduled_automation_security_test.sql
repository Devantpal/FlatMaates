-- scheduled_automation_security_test.sql
-- Phase 8.3: Security, eligibility, boundary, preference suppression,
-- deduplication, tenant isolation, and financial safety tests for
-- public.run_scheduled_automation and public.automation_runs.
-- Run inside a rolled-back transaction after migrations 001 through 033.

BEGIN;

-- ============================================================================
-- SETUP
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('a1a00000-0000-0000-0000-000000000001', 'auto_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('a1a00000-0000-0000-0000-000000000002', 'auto_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('a1a00000-0000-0000-0000-000000000003', 'auto_inactive@flatmaates.test', '{"full_name": "Inactive"}'::jsonb),
  ('a2b00000-0000-0000-0000-000000000001', 'auto_flatb@flatmaates.test', '{"full_name": "Flat B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('aa000000-0000-0000-0000-000000000001', 'Auto Flat A', 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000002', 'Auto Flat B', 'a2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('ab000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000003', 'MEMBER', 'LEFT', now()),
  ('ab000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000002', 'a2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- Seed recurring bills & bill instances around 2026-11-30 UTC
INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, active, created_by)
VALUES
  ('ac000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'Internet', 'WIFI',        99900, 3, true, 'a1a00000-0000-0000-0000-000000000001'),
  ('ac000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'Water',    'WATER',       50000, 4, true, 'a1a00000-0000-0000-0000-000000000001'),
  ('ac000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'Power',    'ELECTRICITY', 120000, 29, true, 'a1a00000-0000-0000-0000-000000000001'),
  ('ac000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000001', 'PaidRent', 'RENT',        1000000, 1, true, 'a1a00000-0000-0000-0000-000000000001');

INSERT INTO public.bill_instances (id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, actual_amount_paise, due_date, status, paid_at, created_by)
VALUES
  -- Due in 3 days (2099-12-03 when as_of = 2099-11-30) -> ELIGIBLE
  ('ad000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001', DATE '2099-12-01', 99900, NULL, DATE '2099-12-03', 'PENDING', NULL, 'a1a00000-0000-0000-0000-000000000001'),
  -- Due in 4 days (2099-12-04) -> NOT ELIGIBLE
  ('ad000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000002', DATE '2099-12-01', 50000, NULL, DATE '2099-12-04', 'PENDING', NULL, 'a1a00000-0000-0000-0000-000000000001'),
  -- Overdue (2099-11-29) -> OVERDUE ELIGIBLE
  ('ad000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000003', DATE '2099-11-01', 120000, NULL, DATE '2099-11-29', 'PENDING', NULL, 'a1a00000-0000-0000-0000-000000000001'),
  -- Paid -> NOT ELIGIBLE
  ('ad000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000004', DATE '2099-11-01', 1000000, 1000000, DATE '2099-11-29', 'PAID', timestamptz '2099-11-28T10:00:00Z', 'a1a00000-0000-0000-0000-000000000001');

-- Seed personal loan Rahul -> Devant ₹600 (Rahul owes Devant)
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'a1a00000-0000-0000-0000-000000000001', true);
DO $$
BEGIN
  PERFORM * FROM public.create_personal_transaction(
    'aa000000-0000-0000-0000-000000000001',
    'ab000000-0000-0000-0000-000000000001', -- Rahul
    'ab000000-0000-0000-0000-000000000002', -- Devant
    60000,
    'Personal loan'
  );
END $$;

-- ============================================================================
-- 1. ANON & AUTHENTICATED CANNOT CALL PRIVILEGED SCHEDULER OR READ LEDGER
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.run_scheduled_automation();
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_RUN_SCHEDULER]'; END IF;
  RAISE NOTICE 'PASS [1_ANON_BLOCKED]';
END $$;

SET LOCAL ROLE authenticated;
DO $$
DECLARE
  v_blocked boolean := false;
  v_cnt int;
BEGIN
  BEGIN
    PERFORM * FROM public.run_scheduled_automation();
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [AUTH_RUN_SCHEDULER]'; END IF;

  v_blocked := false;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.automation_runs;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [AUTH_READ_LEDGER]'; END IF;

  RAISE NOTICE 'PASS [2_CLIENT_PRIVILEGES_BLOCKED]';
END $$;

-- ============================================================================
-- 2. SERVER EXECUTION: BOUNDARIES, PERSPECTIVE, INACTIVE, TENANT, DEDUP
-- ============================================================================
RESET ROLE;
DO $$
DECLARE
  v_run public.automation_runs;
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  -- Malformed parameter rejected
  BEGIN
    PERFORM * FROM public.run_scheduled_automation(timestamptz '2099-11-30T10:00:00Z', 0, 7);
  EXCEPTION WHEN SQLSTATE '22023' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MALFORMED_DAYS_BEFORE]'; END IF;

  -- First execution at 2099-11-30T10:00:00Z
  SELECT * INTO v_run FROM public.run_scheduled_automation(timestamptz '2099-11-30T10:00:00Z', 3, 7);
  IF v_run.status <> 'COMPLETED' THEN
    RAISE EXCEPTION 'FAIL [RUN_STATUS]: % (%)', v_run.status, v_run.error_message;
  END IF;

  -- Bill due reminder created ONLY for ad000000...0001 (due 2026-12-03), NOT 0002 (2026-12-04)
  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'BILL_DUE_REMINDER' AND entity_id = 'ad000000-0000-0000-0000-000000000001';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [BILL_DUE_COUNT]: expected 2 active members, got %', v_cnt; END IF;

  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'BILL_DUE_REMINDER' AND entity_id = 'ad000000-0000-0000-0000-000000000002';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [BILL_DUE_OUTSIDE_WINDOW]: %', v_cnt; END IF;

  -- Overdue reminder created ONLY for ad000000...0003, NOT paid 0004
  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'BILL_OVERDUE_REMINDER' AND entity_id = 'ad000000-0000-0000-0000-000000000003';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [BILL_OVERDUE_COUNT]: %', v_cnt; END IF;

  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'BILL_OVERDUE_REMINDER' AND entity_id = 'ad000000-0000-0000-0000-000000000004';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [PAID_BILL_REMINDER]: %', v_cnt; END IF;

  -- Personal repayment reminder: ONLY Rahul (debtor) gets it, NOT Devant (creditor)
  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'PERSONAL_REPAYMENT_REMINDER' AND user_id = 'a1a00000-0000-0000-0000-000000000001';
  IF v_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [PERSONAL_REMINDER_DEBTOR]: %', v_cnt; END IF;

  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE event_type = 'PERSONAL_REPAYMENT_REMINDER' AND user_id = 'a1a00000-0000-0000-0000-000000000002';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [PERSONAL_REMINDER_CREDITOR_LEAK]: %', v_cnt; END IF;

  -- Inactive member & Flat B received ZERO notifications from Flat A
  IF (SELECT count(*) FROM public.notifications WHERE user_id = 'a1a00000-0000-0000-0000-000000000003') <> 0 THEN
    RAISE EXCEPTION 'FAIL [INACTIVE_MEMBER_NOTIFIED]';
  END IF;
  IF (SELECT count(*) FROM public.notifications WHERE user_id = 'a2b00000-0000-0000-0000-000000000001' AND flat_id = 'aa000000-0000-0000-0000-000000000001') <> 0 THEN
    RAISE EXCEPTION 'FAIL [CROSS_FLAT_NOTIFIED]';
  END IF;

  -- Second execution in same window -> idempotent, zero new notifications
  SELECT count(*) INTO v_cnt FROM public.notifications WHERE flat_id = 'aa000000-0000-0000-0000-000000000001';
  PERFORM * FROM public.run_scheduled_automation(timestamptz '2099-11-30T10:05:00Z', 3, 7);
  IF (SELECT count(*) FROM public.notifications WHERE flat_id = 'aa000000-0000-0000-0000-000000000001') <> v_cnt THEN
    RAISE EXCEPTION 'FAIL [IDEMPOTENCY_DUPLICATE_NOTIFS]';
  END IF;

  -- Financial safety: bill_instances still PENDING, personal_transactions count still 1
  IF (SELECT status FROM public.bill_instances WHERE id = 'ad000000-0000-0000-0000-000000000003') <> 'PENDING' THEN
    RAISE EXCEPTION 'FAIL [BILL_MUTATED]';
  END IF;
  IF (SELECT count(*) FROM public.personal_transactions WHERE flat_id = 'aa000000-0000-0000-0000-000000000001') <> 1 THEN
    RAISE EXCEPTION 'FAIL [PTX_MUTATED]';
  END IF;

  RAISE NOTICE 'PASS [3_SCHEDULER_ELIGIBILITY_DEDUP_AND_SAFETY]';
END $$;

ROLLBACK;
