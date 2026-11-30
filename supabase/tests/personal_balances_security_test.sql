-- personal_balances_security_test.sql
-- Phase 6.2: Security, RLS, aggregation math, zero-sum, inactive exclusion,
-- cancelled exclusion, and read-only view tests for public.personal_balances.
-- Run inside a rolled-back transaction after applying migrations 001 through 030.

BEGIN;

-- ============================================================================
-- SETUP
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('c1a00000-0000-0000-0000-000000000001', 'pb_owner@flatmaates.test', '{"full_name": "PB Owner"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000002', 'pb_admin@flatmaates.test', '{"full_name": "PB Admin"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000003', 'pb_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000004', 'pb_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000005', 'pb_amit@flatmaates.test', '{"full_name": "Amit"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000006', 'pb_left@flatmaates.test', '{"full_name": "Left Member"}'::jsonb),
  ('c2b00000-0000-0000-0000-000000000001', 'pb_flatb_owner@flatmaates.test', '{"full_name": "PB Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ca000000-0000-0000-0000-000000000001', 'PB Flat A', 'c1a00000-0000-0000-0000-000000000001'),
  ('ca000000-0000-0000-0000-000000000002', 'PB Flat B', 'c2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('cb000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('cb000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('cb000000-0000-0000-0000-000000000003', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('cb000000-0000-0000-0000-000000000004', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000004', 'MEMBER', 'ACTIVE', NULL),
  ('cb000000-0000-0000-0000-000000000005', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000005', 'MEMBER', 'ACTIVE', NULL),
  ('cb000000-0000-0000-0000-000000000006', 'ca000000-0000-0000-0000-000000000001', 'c1a00000-0000-0000-0000-000000000006', 'MEMBER', 'LEFT', now()),
  ('cb000000-0000-0000-0000-000000000007', 'ca000000-0000-0000-0000-000000000002', 'c2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- ============================================================================
-- ANON blocked
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.personal_balances;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon read personal_balances'; END IF;
  RAISE NOTICE 'PASS [ANON_PERSONAL_BALANCES]';
END $$;

-- ============================================================================
-- OWNER: Aggregation, Cancelled exclusion, Inactive exclusion, Zero-sum, Read-only
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_tx_cancel public.personal_transactions;
  v_rahul bigint;
  v_devant bigint;
  v_amit bigint;
  v_owner bigint;
  v_sum bigint;
  v_left_cnt int;
  v_blocked boolean;
BEGIN
  -- Rahul -> Devant ₹1000 (100000)
  PERFORM * FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003',
    'cb000000-0000-0000-0000-000000000004',
    100000,
    'Rahul -> Devant 1000'
  );
  -- Devant -> Rahul ₹400 (40000)
  PERFORM * FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000004',
    'cb000000-0000-0000-0000-000000000003',
    40000,
    'Devant -> Rahul 400'
  );
  -- Amit -> Devant ₹300 (30000)
  PERFORM * FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000005',
    'cb000000-0000-0000-0000-000000000004',
    30000,
    'Amit -> Devant 300'
  );
  -- Cancelled transaction ₹999 (99900) -> must contribute 0
  SELECT * INTO v_tx_cancel FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003',
    'cb000000-0000-0000-0000-000000000004',
    99900,
    'To be cancelled'
  );
  PERFORM * FROM public.cancel_personal_transaction(v_tx_cancel.id);

  SELECT balance_paise INTO v_rahul FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000003';
  SELECT balance_paise INTO v_devant FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000004';
  SELECT balance_paise INTO v_amit FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000005';
  SELECT balance_paise INTO v_owner FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000001';
  SELECT SUM(balance_paise) INTO v_sum FROM public.personal_balances WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';

  IF v_rahul <> -60000 OR v_devant <> 90000 OR v_amit <> -30000 OR v_owner <> 0 OR v_sum <> 0 THEN
    RAISE EXCEPTION 'FAIL [OWNER]: Rahul=%, Devant=%, Amit=%, Owner=%, Sum=%',
      v_rahul, v_devant, v_amit, v_owner, v_sum;
  END IF;

  -- Inactive LEFT member excluded
  SELECT count(*) INTO v_left_cnt FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000006';
  IF v_left_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [INACTIVE]: LEFT member appeared in personal_balances';
  END IF;

  -- Source-of-truth: inserting new RECORDED transaction updates derived balance automatically
  PERFORM * FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000004',
    'cb000000-0000-0000-0000-000000000003',
    10000,
    'Devant -> Rahul 100'
  );
  SELECT balance_paise INTO v_rahul FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000003';
  IF v_rahul <> -50000 THEN
    RAISE EXCEPTION 'FAIL [SOURCE_OF_TRUTH]: Expected Rahul=-50000, got %', v_rahul;
  END IF;

  -- Read-only view: INSERT, UPDATE, DELETE blocked
  v_blocked := false;
  BEGIN
    EXECUTE 'INSERT INTO public.personal_balances (flat_id, member_id, money_given_paise, money_received_paise, balance_paise) VALUES (''ca000000-0000-0000-0000-000000000001'', ''cb000000-0000-0000-0000-000000000001'', 0, 0, 0)';
  EXCEPTION WHEN insufficient_privilege OR feature_not_supported OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: INSERT succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'UPDATE public.personal_balances SET balance_paise = 999 WHERE member_id = ''cb000000-0000-0000-0000-000000000001''';
  EXCEPTION WHEN insufficient_privilege OR feature_not_supported OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: UPDATE succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'DELETE FROM public.personal_balances WHERE member_id = ''cb000000-0000-0000-0000-000000000001''';
  EXCEPTION WHEN insufficient_privilege OR feature_not_supported OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: DELETE succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER_PERSONAL_BALANCES]';
END $$;

-- ============================================================================
-- ADMIN & MEMBER readable
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.personal_balances WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 5 THEN RAISE EXCEPTION 'FAIL [ADMIN]: expected 5 active members, got %', v_cnt; END IF;
  RAISE NOTICE 'PASS [ADMIN_PERSONAL_BALANCES]';
END $$;

SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE v_rahul bigint;
BEGIN
  SELECT balance_paise INTO v_rahul FROM public.personal_balances WHERE member_id = 'cb000000-0000-0000-0000-000000000003';
  IF v_rahul <> -50000 THEN RAISE EXCEPTION 'FAIL [MEMBER]: expected -50000, got %', v_rahul; END IF;
  RAISE NOTICE 'PASS [MEMBER_PERSONAL_BALANCES]';
END $$;

-- ============================================================================
-- INACTIVE & CROSS_TENANT blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000006', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.personal_balances WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [INACTIVE_USER]: saw % rows', v_cnt; END IF;
END $$;

SELECT set_config('request.jwt.claim.sub', 'c2b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.personal_balances WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: saw % Flat A rows', v_cnt; END IF;
  RAISE NOTICE 'PASS [CROSS_TENANT_PERSONAL_BALANCES]';
END $$;

ROLLBACK;
