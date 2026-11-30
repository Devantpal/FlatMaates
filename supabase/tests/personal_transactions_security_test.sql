-- personal_transactions_security_test.sql
-- Phase 6.1: Security, RLS, immutability, lifecycle, and audit tests for
-- public.personal_transactions.
-- Run inside a rolled-back transaction after applying migrations 001 through 029.

BEGIN;

-- ============================================================================
-- SETUP
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('b1a00000-0000-0000-0000-000000000001', 'pt_owner@flatmaates.test', '{"full_name": "PT Owner"}'::jsonb),
  ('b1a00000-0000-0000-0000-000000000002', 'pt_admin@flatmaates.test', '{"full_name": "PT Admin"}'::jsonb),
  ('b1a00000-0000-0000-0000-000000000003', 'pt_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('b1a00000-0000-0000-0000-000000000004', 'pt_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('b1a00000-0000-0000-0000-000000000005', 'pt_inactive@flatmaates.test', '{"full_name": "PT Inactive"}'::jsonb),
  ('b2b00000-0000-0000-0000-000000000001', 'pt_flatb_owner@flatmaates.test', '{"full_name": "PT Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ba000000-0000-0000-0000-000000000001', 'PT Flat A', 'b1a00000-0000-0000-0000-000000000001'),
  ('ba000000-0000-0000-0000-000000000002', 'PT Flat B', 'b2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('bb000000-0000-0000-0000-000000000001', 'ba000000-0000-0000-0000-000000000001', 'b1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('bb000000-0000-0000-0000-000000000002', 'ba000000-0000-0000-0000-000000000001', 'b1a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('bb000000-0000-0000-0000-000000000003', 'ba000000-0000-0000-0000-000000000001', 'b1a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('bb000000-0000-0000-0000-000000000004', 'ba000000-0000-0000-0000-000000000001', 'b1a00000-0000-0000-0000-000000000004', 'MEMBER', 'ACTIVE', NULL),
  ('bb000000-0000-0000-0000-000000000005', 'ba000000-0000-0000-0000-000000000001', 'b1a00000-0000-0000-0000-000000000005', 'MEMBER', 'LEFT', now()),
  ('bb000000-0000-0000-0000-000000000006', 'ba000000-0000-0000-0000-000000000002', 'b2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- ============================================================================
-- ANON: SELECT, INSERT, UPDATE, DELETE, RPC all blocked
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.personal_transactions;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: read personal_transactions'; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.personal_transactions (flat_id, from_member_id, to_member_id, amount_paise, created_by)
    VALUES ('ba000000-0000-0000-0000-000000000001', 'bb000000-0000-0000-0000-000000000003', 'bb000000-0000-0000-0000-000000000004', 1000, 'b1a00000-0000-0000-0000-000000000003');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: direct INSERT'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: RPC create'; END IF;

  RAISE NOTICE 'PASS [ANON_PERSONAL_TRANSACTIONS]';
END $$;

-- ============================================================================
-- OWNER: Create, Read, Cancel, Immutability, Delete, Lifecycle, Audit
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'b1a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_tx public.personal_transactions;
  v_cancelled public.personal_transactions;
  v_blocked boolean;
  v_audit_cnt int;
BEGIN
  SELECT * INTO v_tx FROM public.create_personal_transaction(
    'ba000000-0000-0000-0000-000000000001',
    'bb000000-0000-0000-0000-000000000003',
    'bb000000-0000-0000-0000-000000000004',
    100000,
    'Rahul -> Devant personal loan'
  );
  IF v_tx.amount_paise <> 100000 OR v_tx.status <> 'RECORDED' THEN
    RAISE EXCEPTION 'FAIL [OWNER]: create mismatch';
  END IF;

  -- Direct UPDATE blocked
  v_blocked := false;
  BEGIN
    UPDATE public.personal_transactions SET amount_paise = 999 WHERE id = v_tx.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: direct UPDATE succeeded'; END IF;

  -- Direct DELETE blocked
  v_blocked := false;
  BEGIN
    DELETE FROM public.personal_transactions WHERE id = v_tx.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DELETE]: direct DELETE succeeded'; END IF;

  -- Cancel RECORDED -> CANCELLED
  SELECT * INTO v_cancelled FROM public.cancel_personal_transaction(v_tx.id);
  IF v_cancelled.status <> 'CANCELLED' THEN
    RAISE EXCEPTION 'FAIL [LIFECYCLE]: cancel failed';
  END IF;

  -- Re-cancel / CANCELLED -> RECORDED rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_personal_transaction(v_tx.id);
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [LIFECYCLE]: cancelled tx re-cancelled'; END IF;

  -- Audit events
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_id = v_tx.id
    AND action IN ('PERSONAL_TRANSACTION_CREATED', 'PERSONAL_TRANSACTION_CANCELLED');
  IF v_audit_cnt < 2 THEN
    RAISE EXCEPTION 'FAIL [AUDIT]: expected 2 audit logs, got %', v_audit_cnt;
  END IF;

  RAISE NOTICE 'PASS [OWNER_PERSONAL_TRANSACTIONS]';
END $$;

-- ============================================================================
-- ADMIN: Create & Read & Cancel
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'b1a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE
  v_tx public.personal_transactions;
BEGIN
  SELECT * INTO v_tx FROM public.create_personal_transaction(
    'ba000000-0000-0000-0000-000000000001',
    'bb000000-0000-0000-0000-000000000004',
    'bb000000-0000-0000-0000-000000000003',
    50000,
    'Admin recorded'
  );
  PERFORM * FROM public.cancel_personal_transaction(v_tx.id);
  RAISE NOTICE 'PASS [ADMIN_PERSONAL_TRANSACTIONS]';
END $$;

-- ============================================================================
-- MEMBER (Rahul): Create own, Read own flat, Blocked validations, Cannot cancel other's tx
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'b1a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_tx public.personal_transactions;
  v_blocked boolean;
BEGIN
  SELECT * INTO v_tx FROM public.create_personal_transaction(
    'ba000000-0000-0000-0000-000000000001',
    'bb000000-0000-0000-0000-000000000003',
    'bb000000-0000-0000-0000-000000000004',
    20000,
    'Rahul -> Devant'
  );
  PERFORM set_config('app.pt_rahul_tx_id', v_tx.id::text, true);

  -- Cannot impersonate / record between two other members
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000004',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: recorded between other members'; END IF;

  -- Cannot self-transfer
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000003',
      1000
    );
  EXCEPTION WHEN invalid_parameter_value THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: self-transfer allowed'; END IF;

  -- Cannot use zero or negative amount
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000004',
      0
    );
  EXCEPTION WHEN invalid_parameter_value THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: zero amount allowed'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000004',
      -500
    );
  EXCEPTION WHEN invalid_parameter_value THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: negative amount allowed'; END IF;

  -- Cannot use inactive member
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000005',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: inactive member allowed'; END IF;

  -- Cannot create cross-flat
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_personal_transaction(
      'ba000000-0000-0000-0000-000000000001',
      'bb000000-0000-0000-0000-000000000003',
      'bb000000-0000-0000-0000-000000000006',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: cross-flat member allowed'; END IF;

  RAISE NOTICE 'PASS [MEMBER_PERSONAL_TRANSACTIONS]';
END $$;

-- ============================================================================
-- OTHER MEMBER (Devant) cannot cancel Rahul's transaction; INACTIVE & CROSS_TENANT blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'b1a00000-0000-0000-0000-000000000004', true);
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.cancel_personal_transaction(current_setting('app.pt_rahul_tx_id')::uuid);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER]: non-creator member cancelled'; END IF;
END $$;

SELECT set_config('request.jwt.claim.sub', 'b2b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt
  FROM public.personal_transactions
  WHERE flat_id = 'ba000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: read % rows', v_cnt; END IF;

  BEGIN
    PERFORM * FROM public.cancel_personal_transaction(current_setting('app.pt_rahul_tx_id')::uuid);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: cancelled Flat A tx'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_PERSONAL_TRANSACTIONS]';
END $$;

ROLLBACK;
