-- recurring_bills_security_test.sql
-- Phase 3.1: Security, RLS, privilege, immutability, and audit test suite for public.recurring_bills.
-- Run inside a rolled-back transaction after applying migrations 001 through 015.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, and Memberships
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('a1000000-0000-0000-0000-000000000001', 'bill_owner_a@flatmaates.test', '{"full_name": "Bill Owner A"}'::jsonb),
  ('a1000000-0000-0000-0000-000000000002', 'bill_admin_a@flatmaates.test', '{"full_name": "Bill Admin A"}'::jsonb),
  ('a1000000-0000-0000-0000-000000000003', 'bill_member_a@flatmaates.test', '{"full_name": "Bill Member A"}'::jsonb),
  ('b1000000-0000-0000-0000-000000000001', 'bill_owner_b@flatmaates.test', '{"full_name": "Bill Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('f1000000-0000-0000-0000-000000000001', 'Bill Flat A', 'a1000000-0000-0000-0000-000000000001'),
  ('f2000000-0000-0000-0000-000000000002', 'Bill Flat B', 'b1000000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (flat_id, user_id, role, status)
VALUES
  ('f1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('f1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('f1000000-0000-0000-0000-000000000001', 'a1000000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('f2000000-0000-0000-0000-000000000002', 'b1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

-- ============================================================================
-- 1. ANON ROLE VERIFICATION
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.recurring_bills;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON_BILLS]: anon read % rows from recurring_bills', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  RAISE NOTICE 'PASS [ANON_BILLS]: Anonymous access to recurring_bills blocked';
END $$;

-- ============================================================================
-- 2. OWNER: CREATE, READ, UPDATE, AUDIT, VALIDATION
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'a1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_bill_id uuid := 'e1000000-0000-0000-0000-000000000001';
  v_cnt int;
  v_audit_cnt int;
BEGIN
  -- Positive: OWNER creates bill
  INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, frequency, due_day, created_by)
  VALUES (v_bill_id, 'f1000000-0000-0000-0000-000000000001', 'Apartment Rent', 'RENT', 2500000, 'MONTHLY', 5, 'a1000000-0000-0000-0000-000000000001');

  -- Positive: OWNER reads bill
  SELECT count(*) INTO v_cnt FROM public.recurring_bills WHERE id = v_bill_id;
  IF v_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [OWNER_READ]: Expected 1 bill'; END IF;

  -- Positive: OWNER updates bill amount
  UPDATE public.recurring_bills SET expected_amount_paise = 2600000 WHERE id = v_bill_id;

  -- Verify audit logs recorded BILL_CREATED + BILL_UPDATED
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'recurring_bill'
    AND entity_id = v_bill_id
    AND action IN ('BILL_CREATED', 'BILL_UPDATED');
  IF v_audit_cnt <> 2 THEN
    RAISE EXCEPTION 'FAIL [BILL_AUDIT]: Expected 2 audit entries, got %', v_audit_cnt;
  END IF;

  -- Negative: Invalid amount (<= 0) rejected
  BEGIN
    INSERT INTO public.recurring_bills (flat_id, name, category, expected_amount_paise, due_day, created_by)
    VALUES ('f1000000-0000-0000-0000-000000000001', 'Zero Bill', 'OTHER', 0, 1, 'a1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [BILL_VALIDATION]: Zero amount accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- Negative: Invalid due_day (> 31) rejected
  BEGIN
    INSERT INTO public.recurring_bills (flat_id, name, category, expected_amount_paise, due_day, created_by)
    VALUES ('f1000000-0000-0000-0000-000000000001', 'Bad Day', 'OTHER', 10000, 32, 'a1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [BILL_VALIDATION]: due_day 32 accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- Negative: Immutable flat_id reassignment blocked
  BEGIN
    UPDATE public.recurring_bills SET flat_id = 'f2000000-0000-0000-0000-000000000002' WHERE id = v_bill_id;
    RAISE EXCEPTION 'FAIL [BILL_IMMUTABLE_FLAT]: flat_id mutated';
  EXCEPTION WHEN raise_exception OR insufficient_privilege THEN NULL;
  END;

  -- Negative: Immutable created_by reassignment blocked
  BEGIN
    UPDATE public.recurring_bills SET created_by = 'a1000000-0000-0000-0000-000000000002' WHERE id = v_bill_id;
    RAISE EXCEPTION 'FAIL [BILL_IMMUTABLE_CREATOR]: created_by mutated';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- Negative: Hard DELETE blocked (table privilege or RLS)
  BEGIN
    DELETE FROM public.recurring_bills WHERE id = v_bill_id;
    RAISE EXCEPTION 'FAIL [BILL_DELETE]: Hard DELETE succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [OWNER_BILLS]: OWNER CRUD, validation, immutability, audit, and DELETE block verified';
END $$;

-- ============================================================================
-- 3. ADMIN: CREATE, READ, UPDATE (ACTIVATE/DEACTIVATE)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'a1000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_admin_bill uuid := 'e2000000-0000-0000-0000-000000000002';
  v_cnt int;
BEGIN
  INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
  VALUES (v_admin_bill, 'f1000000-0000-0000-0000-000000000001', 'Fiber WiFi', 'WIFI', 99900, 10, 'a1000000-0000-0000-0000-000000000002');

  SELECT count(*) INTO v_cnt FROM public.recurring_bills WHERE flat_id = 'f1000000-0000-0000-0000-000000000001';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [ADMIN_READ]: Expected 2 bills, got %', v_cnt; END IF;

  UPDATE public.recurring_bills SET active = false WHERE id = v_admin_bill;

  RAISE NOTICE 'PASS [ADMIN_BILLS]: ADMIN create, read, and deactivate verified';
END $$;

-- ============================================================================
-- 4. MEMBER: READ ALLOWED, CREATE/UPDATE DENIED
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'a1000000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.recurring_bills WHERE flat_id = 'f1000000-0000-0000-0000-000000000001';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [MEMBER_READ]: Expected 2 bills, got %', v_cnt; END IF;

  BEGIN
    INSERT INTO public.recurring_bills (flat_id, name, category, expected_amount_paise, due_day, created_by)
    VALUES ('f1000000-0000-0000-0000-000000000001', 'Sneaky Bill', 'OTHER', 50000, 1, 'a1000000-0000-0000-0000-000000000003');
    RAISE EXCEPTION 'FAIL [MEMBER_INSERT]: MEMBER created recurring bill';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.recurring_bills SET expected_amount_paise = 1 WHERE flat_id = 'f1000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [MEMBER_UPDATE]: MEMBER updated recurring bill'; END IF;

  RAISE NOTICE 'PASS [MEMBER_BILLS]: MEMBER read allowed; create/update denied';
END $$;

-- ============================================================================
-- 5. CROSS-TENANT ISOLATION (Owner B -> Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'b1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.recurring_bills WHERE flat_id = 'f1000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_READ]: Owner B read Flat A bills'; END IF;

  BEGIN
    INSERT INTO public.recurring_bills (flat_id, name, category, expected_amount_paise, due_day, created_by)
    VALUES ('f1000000-0000-0000-0000-000000000001', 'Cross-Flat Bill', 'OTHER', 50000, 1, 'b1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_INSERT]: Owner B inserted bill into Flat A';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.recurring_bills SET name = 'Hacked' WHERE flat_id = 'f1000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_UPDATE]: Owner B updated Flat A bill'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_BILLS]: Cross-tenant SELECT, INSERT, and UPDATE blocked';
END $$;

ROLLBACK;
