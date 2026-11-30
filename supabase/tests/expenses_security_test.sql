-- expenses_security_test.sql
-- Phase 3.5: Security, RLS, privilege, immutability, draft-approval, and audit test suite for public.expenses.
-- Run inside a rolled-back transaction after applying migrations 001 through 019.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, Memberships, Bills, Payment Events, Drafts
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('11a00000-0000-0000-0000-000000000001', 'ex_owner_a@flatmaates.test', '{"full_name": "EX Owner A"}'::jsonb),
  ('11a00000-0000-0000-0000-000000000002', 'ex_admin_a@flatmaates.test', '{"full_name": "EX Admin A"}'::jsonb),
  ('11a00000-0000-0000-0000-000000000003', 'ex_member_a@flatmaates.test', '{"full_name": "EX Member A"}'::jsonb),
  ('22b00000-0000-0000-0000-000000000001', 'ex_owner_b@flatmaates.test', '{"full_name": "EX Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ca000000-0000-0000-0000-000000000001', 'EX Flat A', '11a00000-0000-0000-0000-000000000001'),
  ('ca000000-0000-0000-0000-000000000002', 'EX Flat B', '22b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('cb000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('cb000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('cb000000-0000-0000-0000-000000000003', 'ca000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('cb000000-0000-0000-0000-000000000004', 'ca000000-0000-0000-0000-000000000002', '22b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
VALUES
  ('cc000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', 'Rent A', 'RENT', 2000000, 5, '11a00000-0000-0000-0000-000000000001'),
  ('cc000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000002', 'Rent B', 'RENT', 2500000, 5, '22b00000-0000-0000-0000-000000000001');

INSERT INTO public.bill_instances (id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by)
VALUES
  ('cd000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', 'cc000000-0000-0000-0000-000000000001', DATE '2026-11-01', 2000000, DATE '2026-11-05', '11a00000-0000-0000-0000-000000000001'),
  ('cd000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000002', 'cc000000-0000-0000-0000-000000000002', DATE '2026-11-01', 2500000, DATE '2026-11-05', '22b00000-0000-0000-0000-000000000001');

INSERT INTO public.payment_events (id, flat_id, amount_paise, occurred_at, payment_method, source, created_by)
VALUES
  ('ce000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', 150000, now() - interval '1 hour', 'UPI', 'MANUAL', '11a00000-0000-0000-0000-000000000001'),
  ('ce000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000002', 200000, now() - interval '1 hour', 'UPI', 'MANUAL', '22b00000-0000-0000-0000-000000000001');

INSERT INTO public.expense_drafts (id, flat_id, payment_event_id, created_by, payer_member_id, amount_paise, description, category, draft_source, status, occurred_at)
VALUES
  ('cf000000-0000-0000-0000-000000000001', 'ca000000-0000-0000-0000-000000000001', 'ce000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000001', 'cb000000-0000-0000-0000-000000000001', 150000, 'Approved Groceries', 'GROCERIES', 'PAYMENT_EVENT', 'APPROVED', now() - interval '1 hour'),
  ('cf000000-0000-0000-0000-000000000002', 'ca000000-0000-0000-0000-000000000001', NULL, '11a00000-0000-0000-0000-000000000003', 'cb000000-0000-0000-0000-000000000003', 30000, 'Unapproved Draft', 'HOUSEHOLD', 'MANUAL', 'DRAFT', now() - interval '1 hour'),
  ('cf000000-0000-0000-0000-000000000003', 'ca000000-0000-0000-0000-000000000001', NULL, '11a00000-0000-0000-0000-000000000001', NULL, 40000, 'Rejected Draft', 'OTHER', 'MANUAL', 'REJECTED', now() - interval '1 hour'),
  ('cf000000-0000-0000-0000-000000000004', 'ca000000-0000-0000-0000-000000000002', 'ce000000-0000-0000-0000-000000000002', '22b00000-0000-0000-0000-000000000001', NULL, 200000, 'Flat B Approved', 'RENT', 'PAYMENT_EVENT', 'APPROVED', now() - interval '1 hour');

-- ============================================================================
-- [ANON_EXPENSES] Anonymous SELECT/INSERT/UPDATE blocked
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.expenses;
    IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [ANON_EXPENSES]: anon read % rows', v_cnt; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expenses (flat_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000001', 1000, 'Anon', 'OTHER', now());
    RAISE EXCEPTION 'FAIL [ANON_EXPENSES]: anon inserted expense';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    UPDATE public.expenses SET amount_paise = 1;
    RAISE EXCEPTION 'FAIL [ANON_EXPENSES]: anon updated expense';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [ANON_EXPENSES]: Anonymous SELECT/INSERT/UPDATE blocked';
END $$;

-- ============================================================================
-- [OWNER_EXPENSES], [DRAFT_REUSE], [PAYMENT_PARENT], [BILL_PARENT], [LIFECYCLE], [IMMUTABILITY], [AUDIT], [DELETE_ATTACK]
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_exp public.expenses;
  v_cnt int;
  v_audit_cnt int;
BEGIN
  -- Controlled RPC: APPROVED draft -> Official Expense
  SELECT * INTO v_exp
  FROM public.create_official_expense_from_approved_draft('cf000000-0000-0000-0000-000000000001', NULL);

  IF v_exp.id IS NULL OR v_exp.amount_paise <> 150000 THEN
    RAISE EXCEPTION 'FAIL [OWNER_EXPENSES]: Expected official expense from approved draft';
  END IF;

  -- OWNER can read own flat expense
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE id = v_exp.id;
  IF v_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [OWNER_EXPENSES]: OWNER could not read expense'; END IF;

  -- [AUDIT]: EXPENSE_CREATED logged
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'expense' AND entity_id = v_exp.id AND action = 'EXPENSE_CREATED';
  IF v_audit_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [AUDIT]: Expected 1 EXPENSE_CREATED audit log, got %', v_audit_cnt; END IF;

  -- [DRAFT_REUSE]: Same approved draft cannot produce a second official expense
  BEGIN
    PERFORM * FROM public.create_official_expense_from_approved_draft('cf000000-0000-0000-0000-000000000001', NULL);
    RAISE EXCEPTION 'FAIL [DRAFT_REUSE]: Duplicate official expense from same draft succeeded';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- [LIFECYCLE]: Unapproved (DRAFT) and REJECTED drafts rejected
  DECLARE
    v_blocked boolean := false;
  BEGIN
    BEGIN
      PERFORM * FROM public.create_official_expense_from_approved_draft('cf000000-0000-0000-0000-000000000002', NULL);
    EXCEPTION WHEN raise_exception THEN
      v_blocked := true;
    END;
    IF NOT v_blocked THEN
      RAISE EXCEPTION 'FAIL [LIFECYCLE]: DRAFT became official expense';
    END IF;
  END;

  DECLARE
    v_blocked boolean := false;
  BEGIN
    BEGIN
      PERFORM * FROM public.create_official_expense_from_approved_draft('cf000000-0000-0000-0000-000000000003', NULL);
    EXCEPTION WHEN raise_exception THEN
      v_blocked := true;
    END;
    IF NOT v_blocked THEN
      RAISE EXCEPTION 'FAIL [LIFECYCLE]: REJECTED draft became official expense';
    END IF;
  END;

  -- Invalid amount rejected
  BEGIN
    INSERT INTO public.expenses (flat_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000001', 0, 'Zero', 'OTHER', now());
    RAISE EXCEPTION 'FAIL [OWNER_EXPENSES]: Zero amount accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- [PAYMENT_PARENT]: Cross-flat payment_event rejected
  BEGIN
    INSERT INTO public.expenses (flat_id, payment_event_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', 'ce000000-0000-0000-0000-000000000002', '11a00000-0000-0000-0000-000000000001', 1000, 'Cross PE', 'OTHER', now());
    RAISE EXCEPTION 'FAIL [PAYMENT_PARENT]: Cross-flat payment_event accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- [BILL_PARENT]: Cross-flat bill_instance rejected
  BEGIN
    INSERT INTO public.expenses (flat_id, bill_instance_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', 'cd000000-0000-0000-0000-000000000002', '11a00000-0000-0000-0000-000000000001', 1000, 'Cross BI', 'RENT', now());
    RAISE EXCEPTION 'FAIL [BILL_PARENT]: Cross-flat bill_instance accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- [IMMUTABILITY]: UPDATE blocked (privilege + trigger)
  BEGIN
    UPDATE public.expenses SET amount_paise = 999 WHERE id = v_exp.id;
    RAISE EXCEPTION 'FAIL [IMMUTABILITY]: Official expense amount mutated';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- [DELETE_ATTACK]: DELETE blocked at privilege layer
  BEGIN
    DELETE FROM public.expenses WHERE id = v_exp.id;
    RAISE EXCEPTION 'FAIL [DELETE_ATTACK]: Hard DELETE succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [OWNER_EXPENSES]: Official expense creation, draft reuse block, parent checks, immutability, audit, and DELETE block verified';
END $$;

-- ============================================================================
-- [ADMIN_EXPENSES] ADMIN authorized behavior
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '11a00000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_admin_exp_id uuid := 'da000000-0000-0000-0000-000000000002';
BEGIN
  INSERT INTO public.expenses (id, flat_id, bill_instance_id, created_by, amount_paise, description, category, occurred_at)
  VALUES (v_admin_exp_id, 'ca000000-0000-0000-0000-000000000001', 'cd000000-0000-0000-0000-000000000001', '11a00000-0000-0000-0000-000000000002', 2000000, 'Nov Rent Official', 'RENT', now());

  RAISE NOTICE 'PASS [ADMIN_EXPENSES]: ADMIN official expense creation verified';
END $$;

-- ============================================================================
-- [MEMBER_EXPENSES] MEMBER read allowed, creation/mutation denied
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '11a00000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [MEMBER_EXPENSES]: Expected 2 expenses, got %', v_cnt; END IF;

  BEGIN
    INSERT INTO public.expenses (flat_id, expense_draft_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', 'cf000000-0000-0000-0000-000000000002', '11a00000-0000-0000-0000-000000000003', 30000, 'Bypass', 'HOUSEHOLD', now());
  EXCEPTION
    WHEN insufficient_privilege OR raise_exception THEN
      v_blocked := true;
  END;
  IF NOT v_blocked THEN
    RAISE EXCEPTION 'FAIL [MEMBER_EXPENSES]: MEMBER created official expense from unapproved draft';
  END IF;

  BEGIN
    UPDATE public.expenses SET amount_paise = 1 WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
    RAISE EXCEPTION 'FAIL [MEMBER_EXPENSES]: MEMBER updated official expense';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [MEMBER_EXPENSES]: MEMBER can read expenses but cannot bypass approved-draft requirement';
END $$;

-- ============================================================================
-- [CROSS_TENANT_EXPENSES] Cross-tenant SELECT, INSERT, UPDATE blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '22b00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_EXPENSES]: Owner B read Flat A expenses'; END IF;

  BEGIN
    INSERT INTO public.expenses (flat_id, created_by, amount_paise, description, category, occurred_at)
    VALUES ('ca000000-0000-0000-0000-000000000001', '22b00000-0000-0000-0000-000000000001', 1000, 'Cross', 'OTHER', now());
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_EXPENSES]: Owner B inserted into Flat A';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    UPDATE public.expenses SET description = 'HACK' WHERE flat_id = 'ca000000-0000-0000-0000-000000000001';
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_EXPENSES]: Owner B updated Flat A expense';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [CROSS_TENANT_EXPENSES]: Cross-tenant SELECT, INSERT, and UPDATE blocked';
END $$;

ROLLBACK;
