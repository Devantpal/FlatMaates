-- settlements_security_test.sql
-- Phase 4.2: Security, RLS, lifecycle, immutability, and audit tests for public.settlements.
-- Run inside a rolled-back transaction after applying migrations 001 through 023.

BEGIN;

-- ============================================================================
-- SETUP: Seed Users, Flats, and Memberships
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('51a00000-0000-0000-0000-000000000001', 'st_owner_a@flatmaates.test', '{"full_name": "ST Owner A"}'::jsonb),
  ('51a00000-0000-0000-0000-000000000002', 'st_admin_a@flatmaates.test', '{"full_name": "ST Admin A"}'::jsonb),
  ('51a00000-0000-0000-0000-000000000003', 'st_member_a@flatmaates.test', '{"full_name": "ST Member A"}'::jsonb),
  ('52b00000-0000-0000-0000-000000000001', 'st_owner_b@flatmaates.test', '{"full_name": "ST Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('5a000000-0000-0000-0000-000000000001', 'ST Flat A', '51a00000-0000-0000-0000-000000000001'),
  ('5a000000-0000-0000-0000-000000000002', 'ST Flat B', '52b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('5b000000-0000-0000-0000-000000000001', '5a000000-0000-0000-0000-000000000001', '51a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('5b000000-0000-0000-0000-000000000002', '5a000000-0000-0000-0000-000000000001', '51a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('5b000000-0000-0000-0000-000000000003', '5a000000-0000-0000-0000-000000000001', '51a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('5b000000-0000-0000-0000-000000000004', '5a000000-0000-0000-0000-000000000002', '52b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

-- ============================================================================
-- 1. ANONYMOUS BLOCKED
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  v_blocked := false;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.settlements;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon read settlements'; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.settlements (flat_id, from_member_id, to_member_id, amount_paise, created_by)
    VALUES ('5a000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000003', '5b000000-0000-0000-0000-000000000001', 1000, '51a00000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon inserted settlement'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_settlement('5a000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000003', '5b000000-0000-0000-0000-000000000001', 1000);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon called create_settlement'; END IF;

  RAISE NOTICE 'PASS [ANON_SETTLEMENTS]: Anonymous access and RPCs blocked';
END $$;

-- ============================================================================
-- 2. OWNER: CREATE, VALIDATE, COMPLETE, CANCEL, IMMUTABILITY, AUDIT
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '51a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_s1 public.settlements;
  v_s2 public.settlements;
  v_audit_cnt int;
  v_blocked boolean;
BEGIN
  -- Valid creation
  SELECT * INTO v_s1 FROM public.create_settlement(
    '5a000000-0000-0000-0000-000000000001',
    '5b000000-0000-0000-0000-000000000003',
    '5b000000-0000-0000-0000-000000000001',
    40000,
    'UPI',
    NULL,
    'Dinner repayment'
  );
  IF v_s1.status <> 'PENDING' OR v_s1.confirmed_at IS NOT NULL THEN
    RAISE EXCEPTION 'FAIL [OWNER_CREATE]: Expected PENDING settlement';
  END IF;

  -- Complete settlement (PENDING -> COMPLETED)
  SELECT * INTO v_s1 FROM public.complete_settlement(v_s1.id, 'UPI', 'UTR-SET-001');
  IF v_s1.status <> 'COMPLETED' OR v_s1.confirmed_at IS NULL THEN
    RAISE EXCEPTION 'FAIL [OWNER_COMPLETE]: Expected COMPLETED with confirmed_at';
  END IF;

  -- Invalid lifecycle: COMPLETED -> CANCELLED rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_settlement(v_s1.id);
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [LIFECYCLE]: COMPLETED -> CANCELLED succeeded'; END IF;

  -- Cancel flow (PENDING -> CANCELLED)
  SELECT * INTO v_s2 FROM public.create_settlement(
    '5a000000-0000-0000-0000-000000000001',
    '5b000000-0000-0000-0000-000000000002',
    '5b000000-0000-0000-0000-000000000001',
    20000
  );
  SELECT * INTO v_s2 FROM public.cancel_settlement(v_s2.id);
  IF v_s2.status <> 'CANCELLED' OR v_s2.confirmed_at IS NOT NULL THEN
    RAISE EXCEPTION 'FAIL [OWNER_CANCEL]: Expected CANCELLED without confirmed_at';
  END IF;

  -- Invalid lifecycle: CANCELLED -> COMPLETED rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.complete_settlement(v_s2.id);
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [LIFECYCLE]: CANCELLED -> COMPLETED succeeded'; END IF;

  -- Audit verification
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'settlement'
    AND action IN ('SETTLEMENT_CREATED', 'SETTLEMENT_COMPLETED', 'SETTLEMENT_CANCELLED');
  IF v_audit_cnt < 4 THEN RAISE EXCEPTION 'FAIL [AUDIT]: Expected >= 4 settlement audit logs, got %', v_audit_cnt; END IF;

  -- Invalid amount (<= 0) rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_settlement('5a000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000003', '5b000000-0000-0000-0000-000000000001', 0);
  EXCEPTION WHEN invalid_parameter_value THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [VALIDATION]: Zero amount accepted'; END IF;

  -- Self-settlement rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_settlement('5a000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000001', 1000);
  EXCEPTION WHEN invalid_parameter_value THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [VALIDATION]: Self-settlement accepted'; END IF;

  -- Cross-flat participant rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_settlement('5a000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000001', '5b000000-0000-0000-0000-000000000004', 1000);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_PARTICIPANT]: Cross-flat recipient accepted'; END IF;

  -- Immutability: direct UPDATE & DELETE blocked
  v_blocked := false;
  BEGIN
    UPDATE public.settlements SET amount_paise = 1 WHERE id = v_s1.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: Direct UPDATE succeeded'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.settlements WHERE id = v_s1.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DELETE_ATTACK]: Direct DELETE succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER_SETTLEMENTS]: Create, complete, cancel, validation, immutability, and audit verified';
END $$;

-- ============================================================================
-- 3. ADMIN SAME-FLAT BEHAVIOR
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '51a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE v_s public.settlements;
BEGIN
  SELECT * INTO v_s FROM public.create_settlement(
    '5a000000-0000-0000-0000-000000000001',
    '5b000000-0000-0000-0000-000000000002',
    '5b000000-0000-0000-0000-000000000001',
    15000
  );
  PERFORM * FROM public.complete_settlement(v_s.id, 'CASH', 'Cash handed');
  RAISE NOTICE 'PASS [ADMIN_SETTLEMENTS]: ADMIN create and complete verified';
END $$;

-- ============================================================================
-- 4. MEMBER: OWN-SENDER ALLOWED, FABRICATED SENDER BLOCKED, CROSS-TENANT BLOCKED
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '51a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_s public.settlements;
  v_blocked boolean := false;
BEGIN
  -- Own-sender initiation allowed
  SELECT * INTO v_s FROM public.create_settlement(
    '5a000000-0000-0000-0000-000000000001',
    '5b000000-0000-0000-0000-000000000003',
    '5b000000-0000-0000-0000-000000000001',
    10000
  );

  -- Cannot fabricate another member as sender
  BEGIN
    PERFORM * FROM public.create_settlement(
      '5a000000-0000-0000-0000-000000000001',
      '5b000000-0000-0000-0000-000000000002',
      '5b000000-0000-0000-0000-000000000001',
      10000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER_FABRICATE]: MEMBER fabricated sender'; END IF;

  RAISE NOTICE 'PASS [MEMBER_SETTLEMENTS]: Own-sender allowed; fabricated sender blocked';
END $$;

-- ============================================================================
-- 5. CROSS-TENANT ISOLATION (Owner B -> Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '52b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.settlements WHERE flat_id = '5a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_SELECT]: Owner B read Flat A settlements'; END IF;

  BEGIN
    PERFORM * FROM public.create_settlement(
      '5a000000-0000-0000-0000-000000000001',
      '5b000000-0000-0000-0000-000000000004',
      '5b000000-0000-0000-0000-000000000001',
      1000
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_RPC]: Owner B created settlement in Flat A'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_SETTLEMENTS]: Cross-tenant SELECT and RPC blocked';
END $$;

ROLLBACK;
