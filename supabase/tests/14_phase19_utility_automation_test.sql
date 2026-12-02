-- ============================================================================
-- Phase 19: Remote Utility Automation & Reminder Security Test Suite
-- ============================================================================
-- Runs inside a transaction and rolls back all synthetic data.

BEGIN;

CREATE TEMP TABLE _p19_results (
  idx int PRIMARY KEY,
  assertion text NOT NULL,
  status text NOT NULL
) ON COMMIT DROP;

DO $$
DECLARE
  v_owner_a uuid := gen_random_uuid();
  v_member_a uuid := gen_random_uuid();
  v_owner_b uuid := gen_random_uuid();
  v_flat_a uuid := gen_random_uuid();
  v_flat_b uuid := gen_random_uuid();
  v_owner_a_mid uuid;
  v_member_a_mid uuid;
  v_rb_active uuid;
  v_rb_inactive uuid;
  v_bi_id uuid;
  v_gen1 integer;
  v_gen2 integer;
  v_notif1 integer;
  v_items integer;
  v_created integer;
  v_cnt bigint;
  v_ok boolean;
BEGIN
  INSERT INTO auth.users (id, email) VALUES
    (v_owner_a, 'p19_owner_a@example.com'),
    (v_member_a, 'p19_member_a@example.com'),
    (v_owner_b, 'p19_owner_b@example.com');

  INSERT INTO public.flats (id, name, created_by) VALUES
    (v_flat_a, 'P19 Flat A', v_owner_a),
    (v_flat_b, 'P19 Flat B', v_owner_b);

  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_a, v_owner_a, 'OWNER', 'ACTIVE') RETURNING id INTO v_owner_a_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_a, v_member_a, 'MEMBER', 'ACTIVE') RETURNING id INTO v_member_a_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_b, v_owner_b, 'OWNER', 'ACTIVE');

  INSERT INTO public.recurring_bills (
    flat_id, name, category, expected_amount_paise, frequency, due_day, reminder_days_before, active, created_by
  ) VALUES (
    v_flat_a, 'Electricity', 'ELECTRICITY', 240000, 'MONTHLY', 10, 3, true, v_owner_a
  ) RETURNING id INTO v_rb_active;

  INSERT INTO public.recurring_bills (
    flat_id, name, category, expected_amount_paise, frequency, due_day, reminder_days_before, active, created_by
  ) VALUES (
    v_flat_a, 'Old Cable', 'OTHER', 50000, 'MONTHLY', 15, 3, false, v_owner_a
  ) RETURNING id INTO v_rb_inactive;

  -- 1. Cross-flat generate_flat_monthly_bills blocked
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_b::text, true);
  v_ok := false;
  BEGIN
    PERFORM * FROM public.generate_flat_monthly_bills(v_flat_a, DATE '2026-01-01');
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  RESET ROLE;
  ASSERT v_ok, '1. Cross-flat generate_flat_monthly_bills must fail';
  INSERT INTO _p19_results VALUES (1, 'cross_flat_monthly_bill_generation_blocked', 'PASS');

  -- 2. Monthly generation creates exactly 1 PENDING bill instance for active utility (skips inactive)
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  SELECT bills_generated, notifications_created INTO v_gen1, v_notif1
  FROM public.generate_flat_monthly_bills(v_flat_a, DATE '2026-01-01');
  RESET ROLE;
  ASSERT v_gen1 = 1, '2a. Expected 1 monthly bill generated';
  SELECT id INTO v_bi_id FROM public.bill_instances
  WHERE recurring_bill_id = v_rb_active AND billing_month = DATE '2026-01-01' AND status = 'PENDING';
  ASSERT v_bi_id IS NOT NULL, '2b. Expected PENDING bill instance';
  ASSERT NOT EXISTS (
    SELECT 1 FROM public.bill_instances WHERE recurring_bill_id = v_rb_inactive
  ), '2c. Inactive utility must not generate instance';
  INSERT INTO _p19_results VALUES (2, 'monthly_pending_bill_created_and_inactive_skipped', 'PASS');

  -- 3. Repeated run is idempotent (0 duplicates)
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  SELECT bills_generated INTO v_gen2
  FROM public.generate_flat_monthly_bills(v_flat_a, DATE '2026-01-01');
  RESET ROLE;
  ASSERT v_gen2 = 0, '3. Repeated scheduler run must generate 0 duplicates';
  INSERT INTO _p19_results VALUES (3, 'monthly_generation_idempotent_no_duplicates', 'PASS');

  -- 4. Due reminder respects reminder_days_before (7 Jan -> 3 days before 10 Jan)
  SELECT items_processed, notifications_created INTO v_items, v_created
  FROM public._run_bill_due_reminders(TIMESTAMPTZ '2026-01-07 09:00:00+00', 3);
  ASSERT v_items >= 1 AND v_created >= 2, '4a. Expected reminders for both active flat members';
  SELECT count(*) INTO v_cnt FROM public.notifications
  WHERE flat_id = v_flat_a AND entity_id = v_bi_id AND body LIKE '%due in 3 days%';
  ASSERT v_cnt = 2, '4b. Expected 2 notifications with due in 3 days';
  INSERT INTO _p19_results VALUES (4, 'utility_due_reminder_sent_to_flat_members', 'PASS');

  -- 5. Approval posts official expense with equal split
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  PERFORM public.mark_bill_instance_paid_with_expense(
    v_bi_id,
    240000::bigint,
    v_owner_a_mid,
    now()
  );
  RESET ROLE;
  SELECT count(*) INTO v_cnt FROM public.expenses
  WHERE bill_instance_id = v_bi_id AND amount_paise = 240000 AND status = 'ACTIVE';
  ASSERT v_cnt = 1, '5a. Expected official expense created on approval';
  SELECT count(*) INTO v_cnt FROM public.ledger_entries
  WHERE flat_id = v_flat_a;
  ASSERT v_cnt >= 2, '5b. Expected equal-split ledger entries';
  INSERT INTO _p19_results VALUES (5, 'bill_approval_creates_official_expense_and_equal_split', 'PASS');
END $$;

SELECT idx, assertion, status FROM _p19_results ORDER BY idx;

ROLLBACK;
