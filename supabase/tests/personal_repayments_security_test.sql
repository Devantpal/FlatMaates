-- personal_repayments_security_test.sql
-- Phase 6.4: Security, RLS, immutability, accounting, lifecycle, cancellation,
-- advisory-lock, and audit tests for public.personal_repayments and
-- public.personal_outstanding_balances.
-- Run inside a rolled-back transaction after applying migrations 001 through 031.

BEGIN;

-- ============================================================================
-- SETUP
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('c1a00000-0000-0000-0000-000000000001', 'pr_owner@flatmaates.test', '{"full_name": "PR Owner"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000002', 'pr_admin@flatmaates.test', '{"full_name": "PR Admin"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000003', 'pr_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000004', 'pr_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000005', 'pr_charlie@flatmaates.test', '{"full_name": "Charlie"}'::jsonb),
  ('c1a00000-0000-0000-0000-000000000006', 'pr_inactive@flatmaates.test', '{"full_name": "PR Inactive"}'::jsonb),
  ('c2b00000-0000-0000-0000-000000000001', 'pr_flatb_owner@flatmaates.test', '{"full_name": "PR Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ca000000-0000-0000-0000-000000000001', 'PR Flat A', 'c1a00000-0000-0000-0000-000000000001'),
  ('ca000000-0000-0000-0000-000000000002', 'PR Flat B', 'c2b00000-0000-0000-0000-000000000001');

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
-- 1. ANON: SELECT, INSERT, UPDATE, DELETE, RPC all blocked
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.personal_repayments;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: read personal_repayments'; END IF;

  v_blocked := false;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: read personal_outstanding_balances'; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.personal_repayments (flat_id, from_member_id, to_member_id, amount_paise, created_by)
    VALUES ('ca000000-0000-0000-0000-000000000001', 'cb000000-0000-0000-0000-000000000003', 'cb000000-0000-0000-0000-000000000004', 1000, 'c1a00000-0000-0000-0000-000000000003');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: direct INSERT'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: RPC create_personal_repayment'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_personal_repayment('00000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: RPC cancel_personal_repayment'; END IF;

  RAISE NOTICE 'PASS [1_ANON_PERSONAL_REPAYMENTS]';
END $$;

-- ============================================================================
-- 2. BASIC REPAYMENT, OVER REPAYMENT, BOUNDARY, FULL REPAYMENT, CANCELLATION
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000003', true); -- Rahul

DO $$
DECLARE
  v_tx public.personal_transactions;
  v_rep1_id uuid;
  v_rep2_id uuid;
  v_rep_row public.personal_repayments;
  v_cancelled public.personal_repayments;
  v_out bigint;
  v_cnt int;
  v_blocked boolean;
  v_lock_cnt int;
  v_expected_key bigint;
BEGIN
  -- Rahul -> Devant ₹1000 (100000 paise)
  SELECT * INTO v_tx FROM public.create_personal_transaction(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003', -- Rahul
    'cb000000-0000-0000-0000-000000000004', -- Devant
    100000,
    'Rahul -> Devant personal loan'
  );

  SELECT outstanding_paise INTO v_out
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
    AND debtor_member_id = 'cb000000-0000-0000-0000-000000000003'
    AND creditor_member_id = 'cb000000-0000-0000-0000-000000000004';
  IF v_out <> 100000 THEN
    RAISE EXCEPTION 'FAIL [BASIC]: expected initial outstanding 100000, got %', v_out;
  END IF;

  -- Rahul repays Devant ₹400 (40000 paise)
  v_rep1_id := public.create_personal_repayment(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003',
    'cb000000-0000-0000-0000-000000000004',
    40000,
    'Partial repayment'
  );

  -- Verify transaction-scoped advisory lock was acquired for normalized pair
  v_expected_key := hashtextextended(
    'ca000000-0000-0000-0000-000000000001:cb000000-0000-0000-0000-000000000003:cb000000-0000-0000-0000-000000000004',
    0
  );
  SELECT count(*) INTO v_lock_cnt
  FROM pg_locks
  WHERE locktype = 'advisory'
    AND granted = true
    AND pid = pg_backend_pid()
    AND ((classid::bigint << 32) | (objid::bigint & x'FFFFFFFF'::bigint)) = v_expected_key;
  IF v_lock_cnt < 1 THEN
    RAISE EXCEPTION 'FAIL [LOCK]: expected advisory lock % to be held in pg_locks', v_expected_key;
  END IF;

  SELECT outstanding_paise INTO v_out
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
    AND debtor_member_id = 'cb000000-0000-0000-0000-000000000003'
    AND creditor_member_id = 'cb000000-0000-0000-0000-000000000004';
  IF v_out <> 60000 THEN
    RAISE EXCEPTION 'FAIL [BASIC]: expected outstanding 60000 after 40000 repayment, got %', v_out;
  END IF;

  -- Over repayment: attempt ₹601 (60100 paise) -> REJECTED
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      60100
    );
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [OVER_REPAYMENT]: 60100 should be rejected'; END IF;

  -- Wrong direction: Devant -> Rahul ₹100 while Rahul owes Devant -> REJECTED
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000004',
      'cb000000-0000-0000-0000-000000000003',
      10000
    );
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [WRONG_DIRECTION]: Devant->Rahul should be rejected'; END IF;

  -- Boundary & full repayment: ₹600 (60000 paise) -> ALLOWED
  v_rep2_id := public.create_personal_repayment(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003',
    'cb000000-0000-0000-0000-000000000004',
    60000,
    'Final repayment'
  );

  SELECT count(*) INTO v_cnt
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [FULL_REPAYMENT]: expected 0 outstanding rows, got %', v_cnt;
  END IF;

  -- Second attempt of ₹600 (simulating post-commit concurrent loser) -> REJECTED
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      60000
    );
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [POST_FULL]: second 60000 repayment should be rejected'; END IF;

  -- Direct INSERT / UPDATE / DELETE blocked for authenticated
  v_blocked := false;
  BEGIN
    INSERT INTO public.personal_repayments (flat_id, from_member_id, to_member_id, amount_paise, created_by)
    VALUES ('ca000000-0000-0000-0000-000000000001', 'cb000000-0000-0000-0000-000000000003', 'cb000000-0000-0000-0000-000000000004', 100, 'c1a00000-0000-0000-0000-000000000003');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [SECURITY]: direct INSERT should be denied'; END IF;

  v_blocked := false;
  BEGIN
    UPDATE public.personal_repayments SET amount_paise = 1 WHERE id = v_rep2_id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [SECURITY]: direct UPDATE should be denied'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.personal_repayments WHERE id = v_rep2_id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [SECURITY]: direct DELETE should be denied'; END IF;

  -- Cancellation: cancel ₹600 repayment -> outstanding restored to 60000
  SELECT * INTO v_cancelled FROM public.cancel_personal_repayment(v_rep2_id);
  IF v_cancelled.status <> 'CANCELLED' THEN
    RAISE EXCEPTION 'FAIL [CANCEL]: expected CANCELLED, got %', v_cancelled.status;
  END IF;

  SELECT outstanding_paise INTO v_out
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
    AND debtor_member_id = 'cb000000-0000-0000-0000-000000000003'
    AND creditor_member_id = 'cb000000-0000-0000-0000-000000000004';
  IF v_out <> 60000 THEN
    RAISE EXCEPTION 'FAIL [CANCEL]: expected outstanding restored to 60000, got %', v_out;
  END IF;

  -- Original personal transaction must remain RECORDED and 100000
  SELECT status, amount_paise INTO v_tx.status, v_tx.amount_paise
  FROM public.personal_transactions
  WHERE id = v_tx.id;
  IF v_tx.status <> 'RECORDED' OR v_tx.amount_paise <> 100000 THEN
    RAISE EXCEPTION 'FAIL [CANCEL]: original personal transaction was mutated';
  END IF;

  -- Double cancel rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_personal_repayment(v_rep2_id);
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CANCEL]: double cancel should be rejected'; END IF;

  -- Audit logs created
  SELECT count(*) INTO v_cnt
  FROM public.audit_logs
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
    AND entity_type = 'personal_repayment'
    AND action IN ('PERSONAL_REPAYMENT_CREATED', 'PERSONAL_REPAYMENT_CANCELLED');
  IF v_cnt <> 3 THEN
    RAISE EXCEPTION 'FAIL [AUDIT]: expected 3 personal_repayment audit rows, got %', v_cnt;
  END IF;

  -- Invalid inputs: 0, negative, self, inactive, cross-flat
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      0
    );
  EXCEPTION WHEN SQLSTATE '22023' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID]: 0 amount should be rejected'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      -500
    );
  EXCEPTION WHEN SQLSTATE '22023' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID]: negative amount should be rejected'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000003',
      1000
    );
  EXCEPTION WHEN SQLSTATE '22023' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID]: self repayment should be rejected'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000006', -- LEFT member
      'cb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID]: inactive member should be rejected'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000007', -- Flat B member
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID]: cross-flat member should be rejected'; END IF;

  RAISE NOTICE 'PASS [2_ACCOUNTING_BOUNDARY_CANCELLATION_INVALID]';
END $$;

-- ============================================================================
-- 3. AUTHORIZATION: THIRD-PARTY MEMBER, INACTIVE CALLER, CROSS-TENANT
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000005', true); -- Charlie (MEMBER)
DO $$
DECLARE
  v_blocked boolean := false;
  v_rep_id uuid;
BEGIN
  -- Charlie cannot create repayment between Rahul & Devant
  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [AUTH]: Charlie should not create repayment for Rahul->Devant'; END IF;

  -- Charlie cannot cancel Rahul's repayment
  SELECT id INTO v_rep_id
  FROM public.personal_repayments
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
    AND status = 'RECORDED'
  LIMIT 1;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_personal_repayment(v_rep_id);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [AUTH]: Charlie should not cancel Rahul repayment'; END IF;

  RAISE NOTICE 'PASS [3_MEMBER_AUTHORIZATION]';
END $$;

-- Inactive caller denied
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000006', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt
  FROM public.personal_repayments
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [INACTIVE]: inactive member read personal_repayments'; END IF;

  SELECT count(*) INTO v_cnt
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [INACTIVE]: inactive member read personal_outstanding_balances'; END IF;

  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INACTIVE]: inactive caller RPC should be denied'; END IF;

  RAISE NOTICE 'PASS [4_INACTIVE_CALLER_DENIED]';
END $$;

-- Cross-tenant (Flat B owner) denied
SELECT set_config('request.jwt.claim.sub', 'c2b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt
  FROM public.personal_repayments
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: Flat B read Flat A personal_repayments'; END IF;

  SELECT count(*) INTO v_cnt
  FROM public.personal_outstanding_balances
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: Flat B read Flat A personal_outstanding_balances'; END IF;

  BEGIN
    PERFORM public.create_personal_repayment(
      'ca000000-0000-0000-0000-000000000001',
      'cb000000-0000-0000-0000-000000000003',
      'cb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: Flat B RPC create should be denied'; END IF;

  RAISE NOTICE 'PASS [5_CROSS_TENANT_DENIED]';
END $$;

-- ============================================================================
-- 4. OWNER / ADMIN CAN RECORD & CANCEL, AND IMMUTABILITY TRIGGER CHECK
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1a00000-0000-0000-0000-000000000002', true); -- Admin
DO $$
DECLARE
  v_rep_id uuid;
  v_cancelled public.personal_repayments;
BEGIN
  v_rep_id := public.create_personal_repayment(
    'ca000000-0000-0000-0000-000000000001',
    'cb000000-0000-0000-0000-000000000003',
    'cb000000-0000-0000-0000-000000000004',
    10000,
    'Admin recorded'
  );
  SELECT * INTO v_cancelled FROM public.cancel_personal_repayment(v_rep_id);
  IF v_cancelled.status <> 'CANCELLED' THEN
    RAISE EXCEPTION 'FAIL [ADMIN]: admin cancel failed';
  END IF;
  RAISE NOTICE 'PASS [6_ADMIN_RECORD_AND_CANCEL]';
END $$;

RESET ROLE;
DO $$
DECLARE
  v_rep_id uuid;
  v_blocked boolean := false;
BEGIN
  SELECT id INTO v_rep_id
  FROM public.personal_repayments
  WHERE flat_id = 'ca000000-0000-0000-0000-000000000001'
  LIMIT 1;

  BEGIN
    UPDATE public.personal_repayments SET amount_paise = 999 WHERE id = v_rep_id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: trigger allowed amount_paise update'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.personal_repayments WHERE id = v_rep_id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: trigger allowed DELETE'; END IF;

  RAISE NOTICE 'PASS [7_IMMUTABILITY_TRIGGER]';
END $$;

ROLLBACK;
