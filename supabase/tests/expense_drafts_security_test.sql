-- expense_drafts_security_test.sql
-- Phase 3.4: Security, RLS, privilege, immutability, deduplication, and audit test suite for public.expense_drafts.
-- Run inside a rolled-back transaction after applying migrations 001 through 018.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, Memberships, Bills, Payment Events
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('f1000000-0000-0000-0000-000000000001', 'ed_owner_a@flatmaates.test', '{"full_name": "ED Owner A"}'::jsonb),
  ('f1000000-0000-0000-0000-000000000002', 'ed_admin_a@flatmaates.test', '{"full_name": "ED Admin A"}'::jsonb),
  ('f1000000-0000-0000-0000-000000000003', 'ed_member_a@flatmaates.test', '{"full_name": "ED Member A"}'::jsonb),
  ('f2000000-0000-0000-0000-000000000001', 'ed_owner_b@flatmaates.test', '{"full_name": "ED Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('aa000000-0000-0000-0000-000000000001', 'ED Flat A', 'f1000000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000002', 'ED Flat B', 'f2000000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('ab000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('ab000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('ab000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('ab000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000002', 'f2000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
VALUES
  ('ac000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'Rent A', 'RENT', 2000000, 5, 'f1000000-0000-0000-0000-000000000001'),
  ('ac000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000002', 'Rent B', 'RENT', 2500000, 5, 'f2000000-0000-0000-0000-000000000001');

INSERT INTO public.bill_instances (id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by)
VALUES
  ('ad000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001', DATE '2026-11-01', 2000000, DATE '2026-11-05', 'f1000000-0000-0000-0000-000000000001'),
  ('ad000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000002', 'ac000000-0000-0000-0000-000000000002', DATE '2026-11-01', 2500000, DATE '2026-11-05', 'f2000000-0000-0000-0000-000000000001');

INSERT INTO public.payment_events (id, flat_id, amount_paise, occurred_at, payment_method, source, created_by)
VALUES
  ('ae000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 150000, now() - interval '1 hour', 'UPI', 'MANUAL', 'f1000000-0000-0000-0000-000000000001'),
  ('ae000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000002', 200000, now() - interval '1 hour', 'UPI', 'MANUAL', 'f2000000-0000-0000-0000-000000000001');

-- ============================================================================
-- 1 & 2. ANONYMOUS SELECT AND INSERT BLOCKED
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.expense_drafts;
    IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [ANON_SELECT]: anon read % rows', v_cnt; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expense_drafts (
      flat_id, created_by, amount_paise, description, category, draft_source, occurred_at
    )
    VALUES (
      'aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001',
      10000, 'Milk', 'GROCERIES', 'MANUAL', now()
    );
    RAISE EXCEPTION 'FAIL [ANON_INSERT]: anon inserted expense_draft';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [ANON_ED]: Anonymous SELECT and INSERT blocked';
END $$;

-- ============================================================================
-- 3, 8-11, 15-23. OWNER TESTS, VALIDATION, DEDUP, CROSS-PARENT, DELETE, AUDIT
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'f1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_ed1 uuid := 'af000000-0000-0000-0000-000000000001';
  v_audit_cnt int;
  v_has_raw_col boolean;
BEGIN
  -- 23. Verify no raw SMS/notification column exists
  SELECT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'expense_drafts'
      AND column_name IN ('raw_sms', 'raw_text', 'raw_notification', 'sms_body', 'notification_body')
  ) INTO v_has_raw_col;
  IF v_has_raw_col THEN RAISE EXCEPTION 'FAIL [NO_RAW_SMS]: Raw SMS/notification column exists'; END IF;

  -- 3. OWNER creates draft from Payment Event and approves it
  INSERT INTO public.expense_drafts (
    id, flat_id, payment_event_id, created_by, payer_member_id,
    amount_paise, description, category, draft_source, status, occurred_at
  )
  VALUES (
    v_ed1, 'aa000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001',
    'f1000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000001',
    150000, 'Weekly Groceries', 'GROCERIES', 'PAYMENT_EVENT', 'DRAFT', now() - interval '1 hour'
  );

  UPDATE public.expense_drafts SET status = 'APPROVED' WHERE id = v_ed1;

  -- 22. Audit log verification
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'expense_draft' AND entity_id = v_ed1
    AND action IN ('EXPENSE_DRAFT_CREATED', 'EXPENSE_DRAFT_APPROVED');
  IF v_audit_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [ED_AUDIT]: Expected 2 audit logs, got %', v_audit_cnt; END IF;

  -- 18. Duplicate active draft from same Payment Event blocked
  BEGIN
    INSERT INTO public.expense_drafts (
      flat_id, payment_event_id, created_by, amount_paise, description, category, draft_source, occurred_at
    )
    VALUES (
      'aa000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000001',
      'f1000000-0000-0000-0000-000000000001', 150000, 'Dup Groceries', 'GROCERIES', 'PAYMENT_EVENT', now()
    );
    RAISE EXCEPTION 'FAIL [ED_DEDUP]: Duplicate active draft from same payment_event succeeded';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- 8, 9, 10, 11. Validation checks
  BEGIN
    INSERT INTO public.expense_drafts (flat_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 0, 'Bad', 'OTHER', 'MANUAL', now());
    RAISE EXCEPTION 'FAIL [ED_AMOUNT]: Zero amount accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expense_drafts (flat_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 1000, 'X', 'OTHER', 'MANUAL', now());
    RAISE EXCEPTION 'FAIL [ED_DESC]: Short description accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  BEGIN
    EXECUTE $q$
      INSERT INTO public.expense_drafts (flat_id, created_by, amount_paise, description, category, draft_source, occurred_at)
      VALUES ('aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 1000, 'Valid Desc', 'INVALID_CAT', 'MANUAL', now())
    $q$;
    RAISE EXCEPTION 'FAIL [ED_CAT]: Invalid category accepted';
  EXCEPTION WHEN invalid_text_representation THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expense_drafts (flat_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 1000, 'Missing PE', 'OTHER', 'PAYMENT_EVENT', now());
    RAISE EXCEPTION 'FAIL [ED_SOURCE_LINK]: PAYMENT_EVENT without payment_event_id accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- 15, 16, 17. Cross-flat payer, payment_event, bill_instance blocked
  BEGIN
    INSERT INTO public.expense_drafts (flat_id, created_by, payer_member_id, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004', 1000, 'Cross Payer', 'OTHER', 'MANUAL', now());
    RAISE EXCEPTION 'FAIL [ED_CROSS_PAYER]: Cross-flat payer_member_id accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expense_drafts (flat_id, payment_event_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'ae000000-0000-0000-0000-000000000002', 'f1000000-0000-0000-0000-000000000001', 1000, 'Cross PE', 'OTHER', 'PAYMENT_EVENT', now());
    RAISE EXCEPTION 'FAIL [ED_CROSS_PE]: Cross-flat payment_event_id accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    INSERT INTO public.expense_drafts (flat_id, bill_instance_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'ad000000-0000-0000-0000-000000000002', 'f1000000-0000-0000-0000-000000000001', 1000, 'Cross BI', 'RENT', 'BILL_INSTANCE', now());
    RAISE EXCEPTION 'FAIL [ED_CROSS_BI]: Cross-flat bill_instance_id accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- 19. Protected fields immutable
  BEGIN
    UPDATE public.expense_drafts SET flat_id = 'aa000000-0000-0000-0000-000000000002' WHERE id = v_ed1;
    RAISE EXCEPTION 'FAIL [ED_IMMUTABLE_FLAT]: flat_id mutated';
  EXCEPTION WHEN raise_exception OR insufficient_privilege THEN NULL;
  END;

  -- 21. Hard DELETE blocked
  BEGIN
    DELETE FROM public.expense_drafts WHERE id = v_ed1;
    RAISE EXCEPTION 'FAIL [ED_DELETE]: Hard DELETE succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [OWNER_ED]: OWNER CRUD, validation, dedup, cross-parent checks, audit, and DELETE block verified';
END $$;

-- ============================================================================
-- 4. ADMIN CREATE, UPDATE, APPROVE
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'f1000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_ed_admin uuid := 'af000000-0000-0000-0000-000000000002';
BEGIN
  INSERT INTO public.expense_drafts (
    id, flat_id, bill_instance_id, created_by, amount_paise, description, category, draft_source, occurred_at
  )
  VALUES (
    v_ed_admin, 'aa000000-0000-0000-0000-000000000001', 'ad000000-0000-0000-0000-000000000001',
    'f1000000-0000-0000-0000-000000000002', 2000000, 'Nov Rent Draft', 'RENT', 'BILL_INSTANCE', now()
  );

  UPDATE public.expense_drafts SET status = 'APPROVED' WHERE id = v_ed_admin;

  RAISE NOTICE 'PASS [ADMIN_ED]: ADMIN create and approve verified';
END $$;

-- ============================================================================
-- 5, 6, 7, 20. MEMBER CREATE, EDIT OWN DRAFT, CANNOT APPROVE OR EDIT TERMINAL
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'f1000000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_ed_mem uuid := 'af000000-0000-0000-0000-000000000003';
  v_rows int;
BEGIN
  -- 5 & 6. MEMBER creates & edits own DRAFT
  INSERT INTO public.expense_drafts (
    id, flat_id, created_by, amount_paise, description, category, draft_source, occurred_at
  )
  VALUES (
    v_ed_mem, 'aa000000-0000-0000-0000-000000000001', 'f1000000-0000-0000-0000-000000000003',
    25000, 'Cleaning Supplies', 'HOUSEHOLD', 'MANUAL', now()
  );

  UPDATE public.expense_drafts
  SET description = 'Cleaning Supplies (Updated)', status = 'EDITED'
  WHERE id = v_ed_mem;

  -- 7. MEMBER cannot approve own draft
  BEGIN
    UPDATE public.expense_drafts SET status = 'APPROVED' WHERE id = v_ed_mem;
    RAISE EXCEPTION 'FAIL [MEMBER_APPROVE]: MEMBER approved own draft';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- 20. MEMBER cannot modify finalized/approved draft created by OWNER
  UPDATE public.expense_drafts SET description = 'Tampered' WHERE id = 'af000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [MEMBER_EDIT_APPROVED]: MEMBER modified approved draft'; END IF;

  RAISE NOTICE 'PASS [MEMBER_ED]: MEMBER edit allowed on own editable draft; approval & terminal edits blocked';
END $$;

-- ============================================================================
-- 12, 13, 14. CROSS-TENANT ISOLATION (Owner B -> Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'f2000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expense_drafts WHERE flat_id = 'aa000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_SELECT]: Owner B read Flat A drafts'; END IF;

  BEGIN
    INSERT INTO public.expense_drafts (flat_id, created_by, amount_paise, description, category, draft_source, occurred_at)
    VALUES ('aa000000-0000-0000-0000-000000000001', 'f2000000-0000-0000-0000-000000000001', 1000, 'Cross', 'OTHER', 'MANUAL', now());
    RAISE EXCEPTION 'FAIL [CROSS_INSERT]: Owner B inserted into Flat A';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.expense_drafts SET description = 'HACK' WHERE flat_id = 'aa000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_UPDATE]: Owner B updated Flat A draft'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_ED]: Cross-tenant SELECT, INSERT, and UPDATE blocked';
END $$;

ROLLBACK;
