-- member_balances_security_test.sql
-- Phase 4.1: Security, RLS, accounting, zero-sum, and immutability tests for public.member_balances.
-- Run inside a rolled-back transaction after applying migrations 001 through 022.

BEGIN;

-- ============================================================================
-- SETUP: Seed Users, Flats, Members, Expenses, Splits, and Ledger Entries
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('41a00000-0000-0000-0000-000000000001', 'mb_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('41a00000-0000-0000-0000-000000000002', 'mb_admin@flatmaates.test', '{"full_name": "Admin A"}'::jsonb),
  ('41a00000-0000-0000-0000-000000000003', 'mb_member_b@flatmaates.test', '{"full_name": "Member B"}'::jsonb),
  ('41a00000-0000-0000-0000-000000000004', 'mb_idle@flatmaates.test', '{"full_name": "Idle Member"}'::jsonb),
  ('41a00000-0000-0000-0000-000000000005', 'mb_left@flatmaates.test', '{"full_name": "Left Member"}'::jsonb),
  ('42b00000-0000-0000-0000-000000000001', 'mb_owner_b@flatmaates.test', '{"full_name": "Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by, status)
VALUES
  ('4a000000-0000-0000-0000-000000000001', 'MB Flat A', '41a00000-0000-0000-0000-000000000001', 'ACTIVE'),
  ('4a000000-0000-0000-0000-000000000002', 'MB Flat B', '42b00000-0000-0000-0000-000000000001', 'ACTIVE'),
  ('4a000000-0000-0000-0000-000000000003', 'MB Archived', '41a00000-0000-0000-0000-000000000001', 'ARCHIVED');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('4b000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('4b000000-0000-0000-0000-000000000002', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('4b000000-0000-0000-0000-000000000003', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('4b000000-0000-0000-0000-000000000004', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000004', 'MEMBER', 'ACTIVE', NULL),
  ('4b000000-0000-0000-0000-000000000005', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000005', 'MEMBER', 'LEFT', now()),
  ('4b000000-0000-0000-0000-000000000006', '4a000000-0000-0000-0000-000000000002', '42b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('4b000000-0000-0000-0000-000000000007', '4a000000-0000-0000-0000-000000000003', '41a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- Seed ₹1200 expense paid by Devant; split 400 + 400 + 400 across Devant, Admin A, Member B
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('4c000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 120000, 'Dinner', 'FOOD', now() - interval '1 hour');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('4d000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 40000, '41a00000-0000-0000-0000-000000000001'),
  ('4d000000-0000-0000-0000-000000000002', '4c000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000002', 40000, '41a00000-0000-0000-0000-000000000001'),
  ('4d000000-0000-0000-0000-000000000003', '4c000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000003', 40000, '41a00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 'CREDIT', 120000, NULL, '41a00000-0000-0000-0000-000000000001'),
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 'DEBIT', 40000, '4d000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000001'),
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000002', 'DEBIT', 40000, '4d000000-0000-0000-0000-000000000002', '41a00000-0000-0000-0000-000000000001'),
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000003', 'DEBIT', 40000, '4d000000-0000-0000-0000-000000000003', '41a00000-0000-0000-0000-000000000001');

-- ============================================================================
-- TEST 1 — ANONYMOUS
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.member_balances;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon read member_balances'; END IF;

  RAISE NOTICE 'PASS [TEST 1 - ANONYMOUS]: Anonymous access to member_balances blocked';
END $$;

-- ============================================================================
-- TEST 2, 6, 7, 8, 9, 10, 11, 12, 14, 15 — OWNER & ACCOUNTING INVARIANTS
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '41a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_devant record;
  v_member_b record;
  v_idle record;
  v_flat_sum bigint;
  v_credit_sum bigint;
  v_debit_sum bigint;
  v_left_cnt int;
  v_archived_cnt int;
  v_blocked boolean;
BEGIN
  -- TEST 2 & 7: Devant positive balance (+80000)
  SELECT * INTO v_devant FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001'
    AND member_id = '4b000000-0000-0000-0000-000000000001';
  IF v_devant.credit_paise <> 120000 OR v_devant.debit_paise <> 40000 OR v_devant.balance_paise <> 80000 THEN
    RAISE EXCEPTION 'FAIL [TEST 2/7]: Devant balance mismatch %', v_devant;
  END IF;

  -- TEST 8: Member B negative balance (-40000)
  SELECT * INTO v_member_b FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001'
    AND member_id = '4b000000-0000-0000-0000-000000000003';
  IF v_member_b.credit_paise <> 0 OR v_member_b.debit_paise <> 40000 OR v_member_b.balance_paise <> -40000 THEN
    RAISE EXCEPTION 'FAIL [TEST 8]: Member B balance mismatch %', v_member_b;
  END IF;

  -- TEST 6 & 9: Idle active member appears with 0/0/0
  SELECT * INTO v_idle FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001'
    AND member_id = '4b000000-0000-0000-0000-000000000004';
  IF v_idle.credit_paise <> 0 OR v_idle.debit_paise <> 0 OR v_idle.balance_paise <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 6/9]: Idle member mismatch %', v_idle;
  END IF;

  -- TEST 10 & 11: Flat zero sum and credit == debit
  SELECT SUM(balance_paise), SUM(credit_paise), SUM(debit_paise)
  INTO v_flat_sum, v_credit_sum, v_debit_sum
  FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001';

  IF v_flat_sum <> 0 OR v_credit_sum <> v_debit_sum THEN
    RAISE EXCEPTION 'FAIL [TEST 10/11]: sum=%, credit=%, debit=%', v_flat_sum, v_credit_sum, v_debit_sum;
  END IF;

  -- TEST 14: Inactive (LEFT) member excluded
  SELECT count(*) INTO v_left_cnt FROM public.member_balances
  WHERE member_id = '4b000000-0000-0000-0000-000000000005';
  IF v_left_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TEST 14]: Inactive member exposed'; END IF;

  -- TEST 15: Archived flat member can still read own historical zeroed balance via is_flat_member
  SELECT count(*) INTO v_archived_cnt FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000003';
  IF v_archived_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [TEST 15]: Archived flat active member count=%', v_archived_cnt; END IF;

  -- TEST 12: Immutability (INSERT/UPDATE/DELETE through view blocked)
  v_blocked := false;
  BEGIN
    EXECUTE $q$
      INSERT INTO public.member_balances (flat_id, member_id, credit_paise, debit_paise, balance_paise)
      VALUES ('4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 1, 0, 1)
    $q$;
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN
    v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 12]: INSERT into member_balances succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'UPDATE public.member_balances SET balance_paise = 999';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN
    v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 12]: UPDATE on member_balances succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'DELETE FROM public.member_balances';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN
    v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 12]: DELETE on member_balances succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER & INVARIANTS]: Positive/negative/zero balances, zero-sum, inactive exclusion, and view immutability verified';
END $$;

-- ============================================================================
-- TEST 3 & 4 — ADMIN & MEMBER READ ALLOWED
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '41a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_balances WHERE flat_id = '4a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 4 THEN RAISE EXCEPTION 'FAIL [TEST 3]: ADMIN expected 4 active balances, got %', v_cnt; END IF;
  RAISE NOTICE 'PASS [TEST 3 - ADMIN]: ADMIN read balances verified';
END $$;

SELECT set_config('request.jwt.claim.sub', '41a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_balances WHERE flat_id = '4a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 4 THEN RAISE EXCEPTION 'FAIL [TEST 4]: MEMBER expected 4 active balances, got %', v_cnt; END IF;
  RAISE NOTICE 'PASS [TEST 4 - MEMBER]: MEMBER read balances verified';
END $$;

-- ============================================================================
-- TEST 5 — CROSS TENANT
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '42b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_balances WHERE flat_id = '4a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TEST 5]: Owner B read Flat A balances (%)', v_cnt; END IF;
  RAISE NOTICE 'PASS [TEST 5 - CROSS TENANT]: Cross-tenant balance read blocked';
END $$;

-- ============================================================================
-- TEST 13 — LEDGER SOURCE OF TRUTH (Derived Automatically)
-- ============================================================================
RESET ROLE;
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES ('4c000000-0000-0000-0000-000000000002', '4a000000-0000-0000-0000-000000000001', '41a00000-0000-0000-0000-000000000003', '4b000000-0000-0000-0000-000000000003', 80000, 'WiFi', 'WIFI', now() - interval '1 hour');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('4d000000-0000-0000-0000-000000000004', '4c000000-0000-0000-0000-000000000002', '4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', 40000, '41a00000-0000-0000-0000-000000000003'),
  ('4d000000-0000-0000-0000-000000000005', '4c000000-0000-0000-0000-000000000002', '4a000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000003', 40000, '41a00000-0000-0000-0000-000000000003');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000002', '4b000000-0000-0000-0000-000000000003', 'CREDIT', 80000, NULL, '41a00000-0000-0000-0000-000000000003'),
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000002', '4b000000-0000-0000-0000-000000000001', 'DEBIT', 40000, '4d000000-0000-0000-0000-000000000004', '41a00000-0000-0000-0000-000000000003'),
  ('4a000000-0000-0000-0000-000000000001', '4c000000-0000-0000-0000-000000000002', '4b000000-0000-0000-0000-000000000003', 'DEBIT', 40000, '4d000000-0000-0000-0000-000000000005', '41a00000-0000-0000-0000-000000000003');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '41a00000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_b_bal bigint;
  v_flat_sum bigint;
BEGIN
  -- Member B was -40000; now +80000 credit - 40000 debit = 0!
  SELECT balance_paise INTO v_b_bal FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001'
    AND member_id = '4b000000-0000-0000-0000-000000000003';
  IF v_b_bal <> 0 THEN RAISE EXCEPTION 'FAIL [TEST 13]: Expected Member B balance=0, got %', v_b_bal; END IF;

  SELECT SUM(balance_paise) INTO v_flat_sum FROM public.member_balances
  WHERE flat_id = '4a000000-0000-0000-0000-000000000001';
  IF v_flat_sum <> 0 THEN RAISE EXCEPTION 'FAIL [TEST 13]: Flat sum=%, expected 0', v_flat_sum; END IF;

  RAISE NOTICE 'PASS [TEST 13 - SOURCE OF TRUTH]: Balances derive automatically from ledger_entries';
END $$;

ROLLBACK;
