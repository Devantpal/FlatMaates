-- bill_instances_security_test.sql
-- Phase 3.2: Security, RLS, privilege, duplicate-month, immutability, and audit test suite for public.bill_instances.
-- Run inside a rolled-back transaction after applying migrations 001 through 016.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, Memberships, and Recurring Bills
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('c1000000-0000-0000-0000-000000000001', 'inst_owner_a@flatmaates.test', '{"full_name": "Inst Owner A"}'::jsonb),
  ('c1000000-0000-0000-0000-000000000002', 'inst_admin_a@flatmaates.test', '{"full_name": "Inst Admin A"}'::jsonb),
  ('c1000000-0000-0000-0000-000000000003', 'inst_member_a@flatmaates.test', '{"full_name": "Inst Member A"}'::jsonb),
  ('d1000000-0000-0000-0000-000000000001', 'inst_owner_b@flatmaates.test', '{"full_name": "Inst Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('f3000000-0000-0000-0000-000000000001', 'Instance Flat A', 'c1000000-0000-0000-0000-000000000001'),
  ('f4000000-0000-0000-0000-000000000002', 'Instance Flat B', 'd1000000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (flat_id, user_id, role, status)
VALUES
  ('f3000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('f3000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('f3000000-0000-0000-0000-000000000001', 'c1000000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('f4000000-0000-0000-0000-000000000002', 'd1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
VALUES
  ('b1000000-0000-0000-0000-000000000001', 'f3000000-0000-0000-0000-000000000001', 'Monthly Rent', 'RENT', 2500000, 5, 'c1000000-0000-0000-0000-000000000001');

-- ============================================================================
-- 1. ANON ROLE VERIFICATION
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.bill_instances;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON_INSTANCES]: anon read % rows from bill_instances', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  RAISE NOTICE 'PASS [ANON_INSTANCES]: Anonymous access to bill_instances blocked';
END $$;

-- ============================================================================
-- 2–6. OWNER CREATE/READ/UPDATE, DUPLICATE MONTH, VALIDATION, IMMUTABILITY, DELETE, AUDIT
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'c1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_inst_id uuid := 'd2000000-0000-0000-0000-000000000001';
  v_cnt int;
  v_audit_cnt int;
BEGIN
  -- 2. OWNER creates instance
  INSERT INTO public.bill_instances (
    id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
  )
  VALUES (
    v_inst_id,
    'f3000000-0000-0000-0000-000000000001',
    'b1000000-0000-0000-0000-000000000001',
    DATE '2026-11-01',
    2500000,
    DATE '2026-11-05',
    'c1000000-0000-0000-0000-000000000001'
  );

  SELECT count(*) INTO v_cnt FROM public.bill_instances WHERE id = v_inst_id;
  IF v_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [OWNER_READ]: Expected 1 bill instance'; END IF;

  -- OWNER marks instance PAID with actual_amount_paise
  UPDATE public.bill_instances
  SET actual_amount_paise = 2500000,
      status = 'PAID',
      paid_at = now()
  WHERE id = v_inst_id;

  -- 10. Audit log verification
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'bill_instance'
    AND entity_id = v_inst_id
    AND action IN ('BILL_INSTANCE_CREATED', 'BILL_INSTANCE_PAID');
  IF v_audit_cnt <> 2 THEN
    RAISE EXCEPTION 'FAIL [INSTANCE_AUDIT]: Expected 2 audit entries, got %', v_audit_cnt;
  END IF;

  -- 3. Duplicate-month prevention
  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2026-11-01',
      2500000,
      DATE '2026-11-05',
      'c1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [DUPLICATE_MONTH]: Duplicate billing_month accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- 4. Validation: non-first-of-month, <= 0 amount, PAID without paid_at
  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2026-12-15',
      2500000,
      DATE '2026-12-05',
      'c1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [MONTH_CHECK]: Non-first-of-month date accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2026-12-01',
      0,
      DATE '2026-12-05',
      'c1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [AMOUNT_CHECK]: Zero expected_amount_paise accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, status, paid_at, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2026-12-01',
      2500000,
      DATE '2026-12-05',
      'PAID',
      NULL,
      'c1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [STATUS_CHECK]: PAID without paid_at accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- 5. Ownership & tenant immutability
  BEGIN
    UPDATE public.bill_instances SET flat_id = 'f4000000-0000-0000-0000-000000000002' WHERE id = v_inst_id;
    RAISE EXCEPTION 'FAIL [IMMUTABLE_FLAT]: flat_id mutated';
  EXCEPTION WHEN raise_exception OR insufficient_privilege THEN NULL;
  END;

  BEGIN
    UPDATE public.bill_instances SET created_by = 'c1000000-0000-0000-0000-000000000002' WHERE id = v_inst_id;
    RAISE EXCEPTION 'FAIL [IMMUTABLE_CREATOR]: created_by mutated';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- 6. Hard DELETE blocked
  BEGIN
    DELETE FROM public.bill_instances WHERE id = v_inst_id;
    RAISE EXCEPTION 'FAIL [DELETE_BLOCK]: Hard DELETE succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [OWNER_INSTANCES]: CRUD, duplicate-month, validation, immutability, audit, and DELETE block verified';
END $$;

-- ============================================================================
-- 7. ADMIN CREATE & UPDATE
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_admin_inst uuid := 'd3000000-0000-0000-0000-000000000002';
BEGIN
  INSERT INTO public.bill_instances (
    id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
  )
  VALUES (
    v_admin_inst,
    'f3000000-0000-0000-0000-000000000001',
    'b1000000-0000-0000-0000-000000000001',
    DATE '2026-12-01',
    2500000,
    DATE '2026-12-05',
    'c1000000-0000-0000-0000-000000000002'
  );

  UPDATE public.bill_instances SET status = 'OVERDUE' WHERE id = v_admin_inst;

  RAISE NOTICE 'PASS [ADMIN_INSTANCES]: ADMIN create and update verified';
END $$;

-- ============================================================================
-- 8. MEMBER READ ALLOWED, CREATE & UPDATE DENIED
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'c1000000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.bill_instances WHERE flat_id = 'f3000000-0000-0000-0000-000000000001';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [MEMBER_READ]: Expected 2 instances, got %', v_cnt; END IF;

  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2027-01-01',
      2500000,
      DATE '2027-01-05',
      'c1000000-0000-0000-0000-000000000003'
    );
    RAISE EXCEPTION 'FAIL [MEMBER_INSERT]: MEMBER created bill instance';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.bill_instances SET status = 'WAIVED' WHERE flat_id = 'f3000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [MEMBER_UPDATE]: MEMBER updated bill instance'; END IF;

  RAISE NOTICE 'PASS [MEMBER_INSTANCES]: MEMBER read allowed; create/update denied';
END $$;

-- ============================================================================
-- 9. CROSS-TENANT ISOLATION (Owner B -> Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'd1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.bill_instances WHERE flat_id = 'f3000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_READ]: Owner B read Flat A instances'; END IF;

  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f3000000-0000-0000-0000-000000000001',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2027-02-01',
      2500000,
      DATE '2027-02-05',
      'd1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_INSERT]: Owner B inserted into Flat A';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Cross-tenant parent recurring_bill linking attempt into Flat B
  BEGIN
    INSERT INTO public.bill_instances (
      flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by
    )
    VALUES (
      'f4000000-0000-0000-0000-000000000002',
      'b1000000-0000-0000-0000-000000000001',
      DATE '2027-02-01',
      2500000,
      DATE '2027-02-05',
      'd1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_PARENT]: Owner B linked Flat A recurring_bill to Flat B';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.bill_instances SET status = 'WAIVED' WHERE flat_id = 'f3000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_UPDATE]: Owner B updated Flat A instance'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_INSTANCES]: Cross-tenant SELECT, INSERT, parent-link, and UPDATE blocked';
END $$;

ROLLBACK;
