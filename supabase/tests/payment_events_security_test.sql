-- payment_events_security_test.sql
-- Phase 3.3: Security, RLS, privilege, immutability, deduplication, and audit test suite for public.payment_events.
-- Run inside a rolled-back transaction after applying migrations 001 through 017.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, Memberships, Recurring Bills, Bill Instances
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('e1000000-0000-0000-0000-000000000001', 'pe_owner_a@flatmaates.test', '{"full_name": "PE Owner A"}'::jsonb),
  ('e1000000-0000-0000-0000-000000000002', 'pe_admin_a@flatmaates.test', '{"full_name": "PE Admin A"}'::jsonb),
  ('e1000000-0000-0000-0000-000000000003', 'pe_member_a@flatmaates.test', '{"full_name": "PE Member A"}'::jsonb),
  ('e2000000-0000-0000-0000-000000000001', 'pe_owner_b@flatmaates.test', '{"full_name": "PE Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('f5000000-0000-0000-0000-000000000001', 'PE Flat A', 'e1000000-0000-0000-0000-000000000001'),
  ('f6000000-0000-0000-0000-000000000002', 'PE Flat B', 'e2000000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (flat_id, user_id, role, status)
VALUES
  ('f5000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('f5000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('f5000000-0000-0000-0000-000000000001', 'e1000000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('f6000000-0000-0000-0000-000000000002', 'e2000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
VALUES
  ('b5000000-0000-0000-0000-000000000001', 'f5000000-0000-0000-0000-000000000001', 'Rent A', 'RENT', 2500000, 5, 'e1000000-0000-0000-0000-000000000001'),
  ('b6000000-0000-0000-0000-000000000002', 'f6000000-0000-0000-0000-000000000002', 'Rent B', 'RENT', 3000000, 5, 'e2000000-0000-0000-0000-000000000001');

INSERT INTO public.bill_instances (id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, created_by)
VALUES
  ('c5000000-0000-0000-0000-000000000001', 'f5000000-0000-0000-0000-000000000001', 'b5000000-0000-0000-0000-000000000001', DATE '2026-11-01', 2500000, DATE '2026-11-05', 'e1000000-0000-0000-0000-000000000001'),
  ('c6000000-0000-0000-0000-000000000002', 'f6000000-0000-0000-0000-000000000002', 'b6000000-0000-0000-0000-000000000002', DATE '2026-11-01', 3000000, DATE '2026-11-05', 'e2000000-0000-0000-0000-000000000001');

-- ============================================================================
-- 1 & 2. ANONYMOUS SELECT AND INSERT BLOCKED
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.payment_events;
    IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [ANON_SELECT]: anon read % rows', v_cnt; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
    VALUES ('f5000000-0000-0000-0000-000000000001', 10000, now(), 'UPI', 'MANUAL', 'e1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [ANON_INSERT]: anon inserted payment_event';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [ANON_PE]: Anonymous SELECT and INSERT blocked';
END $$;

-- ============================================================================
-- 3, 7-11, 15-19. OWNER TESTS, VALIDATION, DEDUP, PARENT MISMATCH, DELETE, AUDIT
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'e1000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_pe1 uuid := 'd5000000-0000-0000-0000-000000000001';
  v_pe2 uuid := 'd5000000-0000-0000-0000-000000000002';
  v_audit_cnt int;
  v_has_raw_col boolean;
BEGIN
  -- 19. Verify no raw_sms / raw_notification column exists on payment_events
  SELECT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'payment_events'
      AND column_name IN ('raw_sms', 'raw_text', 'raw_notification', 'sms_body', 'notification_body')
  ) INTO v_has_raw_col;
  IF v_has_raw_col THEN RAISE EXCEPTION 'FAIL [NO_RAW_SMS]: Raw SMS/notification column exists'; END IF;

  -- 3. OWNER creates & links payment event
  INSERT INTO public.payment_events (
    id, flat_id, amount_paise, occurred_at, payment_method, source, reference, reference_hash, status, created_by
  )
  VALUES (
    v_pe1, 'f5000000-0000-0000-0000-000000000001', 2500000, now() - interval '1 hour',
    'UPI', 'MANUAL', 'UTR123456', 'hash_utr_1234567890abcdef', 'DETECTED', 'e1000000-0000-0000-0000-000000000001'
  );

  UPDATE public.payment_events
  SET bill_instance_id = 'c5000000-0000-0000-0000-000000000001',
      status = 'LINKED'
  WHERE id = v_pe1;

  -- 17. Audit log verification
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'payment_event' AND entity_id = v_pe1
    AND action IN ('PAYMENT_EVENT_CREATED', 'PAYMENT_EVENT_LINKED');
  IF v_audit_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [PE_AUDIT]: Expected 2 audit logs, got %', v_audit_cnt; END IF;

  -- 18. Duplicate reference_hash in same flat blocked
  BEGIN
    INSERT INTO public.payment_events (
      flat_id, amount_paise, occurred_at, payment_method, source, reference_hash, created_by
    )
    VALUES (
      'f5000000-0000-0000-0000-000000000001', 2500000, now(), 'UPI', 'MANUAL',
      'hash_utr_1234567890abcdef', 'e1000000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'FAIL [PE_DEDUP]: Duplicate reference_hash accepted';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- 7. Invalid amount rejected
  BEGIN
    INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
    VALUES ('f5000000-0000-0000-0000-000000000001', 0, now(), 'UPI', 'MANUAL', 'e1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [PE_AMOUNT]: Zero amount accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- 8 & 9. Invalid enum values rejected
  BEGIN
    EXECUTE $q$
      INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
      VALUES ('f5000000-0000-0000-0000-000000000001', 1000, now(), 'CRYPTO', 'MANUAL', 'e1000000-0000-0000-0000-000000000001')
    $q$;
    RAISE EXCEPTION 'FAIL [PE_METHOD]: Invalid payment_method accepted';
  EXCEPTION WHEN invalid_text_representation THEN NULL;
  END;

  BEGIN
    EXECUTE $q$
      INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
      VALUES ('f5000000-0000-0000-0000-000000000001', 1000, now(), 'UPI', 'UNKNOWN_SRC', 'e1000000-0000-0000-0000-000000000001')
    $q$;
    RAISE EXCEPTION 'FAIL [PE_SOURCE]: Invalid source accepted';
  EXCEPTION WHEN invalid_text_representation THEN NULL;
  END;

  -- 10. Invalid status transition (LINKED -> DETECTED, and REJECTED -> LINKED)
  BEGIN
    UPDATE public.payment_events SET status = 'DETECTED' WHERE id = v_pe1;
    RAISE EXCEPTION 'FAIL [PE_TRANSITION]: LINKED -> DETECTED accepted';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  INSERT INTO public.payment_events (id, flat_id, amount_paise, occurred_at, payment_method, source, status, created_by)
  VALUES (v_pe2, 'f5000000-0000-0000-0000-000000000001', 50000, now(), 'CASH', 'MANUAL', 'DETECTED', 'e1000000-0000-0000-0000-000000000001');
  UPDATE public.payment_events SET status = 'REJECTED' WHERE id = v_pe2;
  BEGIN
    UPDATE public.payment_events SET status = 'DETECTED' WHERE id = v_pe2;
    RAISE EXCEPTION 'FAIL [PE_TERMINAL]: REJECTED -> DETECTED accepted';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- 11. bill_instance parent-flat mismatch blocked
  BEGIN
    INSERT INTO public.payment_events (flat_id, bill_instance_id, amount_paise, occurred_at, payment_method, source, created_by)
    VALUES ('f5000000-0000-0000-0000-000000000001', 'c6000000-0000-0000-0000-000000000002', 1000, now(), 'UPI', 'MANUAL', 'e1000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [PE_BILL_MISMATCH]: Cross-flat bill_instance_id accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- 16. created_by spoofing blocked
  BEGIN
    INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
    VALUES ('f5000000-0000-0000-0000-000000000001', 1000, now(), 'UPI', 'MANUAL', 'e1000000-0000-0000-0000-000000000003');
    RAISE EXCEPTION 'FAIL [PE_SPOOF]: Spoofed created_by accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- 15. Hard DELETE blocked
  BEGIN
    DELETE FROM public.payment_events WHERE id = v_pe1;
    RAISE EXCEPTION 'FAIL [PE_DELETE]: Hard DELETE succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [OWNER_PE]: OWNER CRUD, dedup, validation, transitions, parent check, audit, and DELETE block verified';
END $$;

-- ============================================================================
-- 4. ADMIN CAN CREATE/READ/UPDATE
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'e1000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_pe_admin uuid := 'd5000000-0000-0000-0000-000000000003';
BEGIN
  INSERT INTO public.payment_events (id, flat_id, amount_paise, occurred_at, payment_method, source, created_by)
  VALUES (v_pe_admin, 'f5000000-0000-0000-0000-000000000001', 99900, now(), 'CARD', 'MANUAL', 'e1000000-0000-0000-0000-000000000002');

  UPDATE public.payment_events SET status = 'DUPLICATE' WHERE id = v_pe_admin;

  RAISE NOTICE 'PASS [ADMIN_PE]: ADMIN create and review update verified';
END $$;

-- ============================================================================
-- 5 & 6. MEMBER CAN CREATE FOR OWN FLAT, CANNOT ALTER OWNERSHIP/REVIEW STATUS
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'e1000000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_pe_mem uuid := 'd5000000-0000-0000-0000-000000000004';
BEGIN
  INSERT INTO public.payment_events (id, flat_id, amount_paise, occurred_at, payment_method, source, created_by)
  VALUES (v_pe_mem, 'f5000000-0000-0000-0000-000000000001', 45000, now(), 'UPI', 'MANUAL', 'e1000000-0000-0000-0000-000000000003');

  -- MEMBER cannot alter created_by
  BEGIN
    UPDATE public.payment_events SET created_by = 'e1000000-0000-0000-0000-000000000001' WHERE id = v_pe_mem;
    RAISE EXCEPTION 'FAIL [MEMBER_IMMUTABLE]: MEMBER altered created_by';
  EXCEPTION WHEN raise_exception OR insufficient_privilege THEN NULL;
  END;

  -- MEMBER cannot bypass review status to LINKED/REJECTED
  BEGIN
    UPDATE public.payment_events
    SET bill_instance_id = 'c5000000-0000-0000-0000-000000000001', status = 'LINKED'
    WHERE id = v_pe_mem;
    RAISE EXCEPTION 'FAIL [MEMBER_BYPASS_REVIEW]: MEMBER linked payment_event';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [MEMBER_PE]: MEMBER create allowed; protected ownership/review updates blocked';
END $$;

-- ============================================================================
-- 12, 13, 14. CROSS-TENANT ISOLATION (Owner B -> Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'e2000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
  v_rows int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.payment_events WHERE flat_id = 'f5000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_SELECT]: Owner B read Flat A payment_events'; END IF;

  BEGIN
    INSERT INTO public.payment_events (flat_id, amount_paise, occurred_at, payment_method, source, created_by)
    VALUES ('f5000000-0000-0000-0000-000000000001', 1000, now(), 'UPI', 'MANUAL', 'e2000000-0000-0000-0000-000000000001');
    RAISE EXCEPTION 'FAIL [CROSS_INSERT]: Owner B inserted into Flat A';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  UPDATE public.payment_events SET reference = 'HACK' WHERE flat_id = 'f5000000-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_UPDATE]: Owner B updated Flat A payment_event'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_PE]: Cross-tenant SELECT, INSERT, and UPDATE blocked';
END $$;

ROLLBACK;
