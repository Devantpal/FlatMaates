-- notifications_security_test.sql
-- Phase 8: Security, RLS, deduplication, immutability, preferences, and
-- read-state authorization tests for public.notifications.
-- Run inside a rolled-back transaction after migrations 001 through 032.

BEGIN;

-- ============================================================================
-- SETUP: Two users in the same flat + one cross-flat user
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('f1a00000-0000-0000-0000-000000000001', 'notif_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('f1a00000-0000-0000-0000-000000000002', 'notif_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('f2b00000-0000-0000-0000-000000000001', 'notif_other@flatmaates.test', '{"full_name": "Other"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('fa000000-0000-0000-0000-000000000001', 'Notif Flat A', 'f1a00000-0000-0000-0000-000000000001'),
  ('fa000000-0000-0000-0000-000000000002', 'Notif Flat B', 'f2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('fb000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', 'f1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('fb000000-0000-0000-0000-000000000002', 'fa000000-0000-0000-0000-000000000001', 'f1a00000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE'),
  ('fb000000-0000-0000-0000-000000000003', 'fa000000-0000-0000-0000-000000000002', 'f2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

-- ============================================================================
-- 1. ANON: ALL READS, WRITES, AND RPCS BLOCKED
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.notifications;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_READ_NOTIFICATIONS]'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.mark_notification_read('00000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_MARK_READ]'; END IF;

  RAISE NOTICE 'PASS [1_ANON_BLOCKED]';
END $$;

-- ============================================================================
-- 2. AUTHORITATIVE EVENT CREATION + DEDUPLICATION + USER ISOLATION
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'f1a00000-0000-0000-0000-000000000001', true); -- Rahul

DO $$
DECLARE
  v_flat uuid := 'fa000000-0000-0000-0000-000000000001';
  v_rahul uuid := 'fb000000-0000-0000-0000-000000000001';
  v_devant uuid := 'fb000000-0000-0000-0000-000000000002';
  v_rep_id uuid;
  v_blocked boolean := false;
BEGIN
  -- Rahul gives Devant ₹1000 -> emits PERSONAL_TRANSACTION_CREATED for Devant
  PERFORM * FROM public.create_personal_transaction(v_flat, v_rahul, v_devant, 100000, 'Loan');
  -- Rahul repays Devant ₹400 -> emits PERSONAL_REPAYMENT_CREATED for Devant
  v_rep_id := public.create_personal_repayment(v_flat, v_rahul, v_devant, 40000, 'Repay');

  -- Direct INSERT / UPDATE / DELETE on notifications blocked for authenticated
  BEGIN
    INSERT INTO public.notifications (user_id, flat_id, event_type, title, body, entity_type, entity_id, dedup_key)
    VALUES ('f1a00000-0000-0000-0000-000000000001', v_flat, 'EXPENSE_CREATED', 'Fake', 'Fake', 'expense', v_rep_id, 'fake:1');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DIRECT_INSERT_NOTIFICATIONS]'; END IF;

  -- Rahul cannot call _emit_notification directly
  v_blocked := false;
  BEGIN
    PERFORM public._emit_notification('f1a00000-0000-0000-0000-000000000001', v_flat, 'EXPENSE_CREATED', 'Fake', 'Fake', 'expense', v_rep_id);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DIRECT_EMIT_RPC]'; END IF;

  -- Rahul (same flat) sees 0 of Devant's notifications
  IF (SELECT count(*) FROM public.notifications WHERE user_id = 'f1a00000-0000-0000-0000-000000000002') <> 0 THEN
    RAISE EXCEPTION 'FAIL [SAME_FLAT_USER_ISOLATION]';
  END IF;

  RAISE NOTICE 'PASS [2_DIRECT_DML_AND_SAME_FLAT_ISOLATION]';
END $$;

-- Switch to Devant: verify notifications exist, mark_notification_read works, idempotent
SELECT set_config('request.jwt.claim.sub', 'f1a00000-0000-0000-0000-000000000002', true); -- Devant
DO $$
DECLARE
  v_cnt int;
  v_notif public.notifications;
  v_read public.notifications;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.notifications;
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [DEVANT_NOTIF_COUNT]: expected 2, got %', v_cnt; END IF;

  SELECT * INTO v_notif FROM public.notifications WHERE event_type = 'PERSONAL_REPAYMENT_CREATED' LIMIT 1;
  IF v_notif.status <> 'UNREAD' THEN RAISE EXCEPTION 'FAIL [INITIAL_UNREAD]'; END IF;

  SELECT * INTO v_read FROM public.mark_notification_read(v_notif.id);
  IF v_read.status <> 'READ' OR v_read.read_at IS NULL THEN RAISE EXCEPTION 'FAIL [MARK_READ]'; END IF;

  -- Idempotent second mark_notification_read
  SELECT * INTO v_read FROM public.mark_notification_read(v_notif.id);
  IF v_read.status <> 'READ' THEN RAISE EXCEPTION 'FAIL [MARK_READ_IDEMPOTENT]'; END IF;

  -- Direct UPDATE / DELETE blocked for authenticated
  BEGIN
    UPDATE public.notifications SET title = 'Tampered' WHERE id = v_notif.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DIRECT_UPDATE_NOTIF]'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.notifications WHERE id = v_notif.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DIRECT_DELETE_NOTIF]'; END IF;

  RAISE NOTICE 'PASS [3_READ_STATE_AND_IMMUTABILITY]';
END $$;

-- Cross-user / cross-flat user cannot mark Devant's notification read
SELECT set_config('request.jwt.claim.sub', 'f2b00000-0000-0000-0000-000000000001', true); -- Flat B Other
DO $$
DECLARE
  v_notif_id uuid;
  v_blocked boolean := false;
BEGIN
  IF (SELECT count(*) FROM public.notifications) <> 0 THEN
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_SELECT]';
  END IF;

  -- Even if Flat B user guesses Devant's notification UUID, mark_notification_read rejects it
  RESET ROLE;
  SELECT id INTO v_notif_id FROM public.notifications WHERE user_id = 'f1a00000-0000-0000-0000-000000000002' LIMIT 1;
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', 'f2b00000-0000-0000-0000-000000000001', true);

  BEGIN
    PERFORM * FROM public.mark_notification_read(v_notif_id);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_USER_MARK_READ]'; END IF;

  RAISE NOTICE 'PASS [4_CROSS_USER_MARK_READ_DENIED]';
END $$;

-- ============================================================================
-- 3. DEDUPLICATION & PREFERENCES (as server)
-- ============================================================================
RESET ROLE;
DO $$
DECLARE
  v_flat uuid := 'fa000000-0000-0000-0000-000000000001';
  v_entity uuid := 'ffffffff-0000-0000-0000-000000000001';
  v_cnt int;
BEGIN
  -- Same event + same recipient twice -> 1 row
  PERFORM public._emit_notification('f1a00000-0000-0000-0000-000000000001', v_flat, 'STATEMENT_FINALIZED', 'Statement', 'Ready', 'monthly_statement', v_entity);
  PERFORM public._emit_notification('f1a00000-0000-0000-0000-000000000001', v_flat, 'STATEMENT_FINALIZED', 'Statement', 'Ready', 'monthly_statement', v_entity);
  SELECT count(*) INTO v_cnt FROM public.notifications WHERE entity_id = v_entity AND user_id = 'f1a00000-0000-0000-0000-000000000001';
  IF v_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [DEDUP_SAME_RECIPIENT]: %', v_cnt; END IF;

  -- Same event + different recipient -> 1 row per recipient
  PERFORM public._emit_notification('f1a00000-0000-0000-0000-000000000002', v_flat, 'STATEMENT_FINALIZED', 'Statement', 'Ready', 'monthly_statement', v_entity);
  SELECT count(*) INTO v_cnt FROM public.notifications WHERE entity_id = v_entity;
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [DEDUP_MULTI_RECIPIENT]: %', v_cnt; END IF;

  RAISE NOTICE 'PASS [5_DEDUPLICATION]';
END $$;

-- ============================================================================
-- 4. PREFERENCES SECURITY & ACCOUNTING INDEPENDENCE
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.upsert_notification_preferences(true, true, true, true, true);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_PREFS]'; END IF;
END $$;

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'f1a00000-0000-0000-0000-000000000002', true); -- Devant
DO $$
DECLARE
  v_pref public.notification_preferences;
  v_blocked boolean := false;
BEGIN
  -- Devant disables personal_repayment_notifications
  SELECT * INTO v_pref FROM public.upsert_notification_preferences(true, true, true, false, true);
  IF v_pref.personal_repayment_notifications <> false THEN
    RAISE EXCEPTION 'FAIL [DEVANT_UPDATE_PREF]';
  END IF;

  -- Direct INSERT/UPDATE/DELETE on notification_preferences blocked
  BEGIN
    UPDATE public.notification_preferences SET personal_repayment_notifications = true WHERE user_id = 'f1a00000-0000-0000-0000-000000000002';
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DIRECT_UPDATE_PREFS]'; END IF;
END $$;

-- Rahul (same flat) & Flat B Other see 0 of Devant's preferences
SELECT set_config('request.jwt.claim.sub', 'f1a00000-0000-0000-0000-000000000001', true); -- Rahul
DO $$
DECLARE
  v_flat uuid := 'fa000000-0000-0000-0000-000000000001';
  v_rahul uuid := 'fb000000-0000-0000-0000-000000000001';
  v_devant uuid := 'fb000000-0000-0000-0000-000000000002';
  v_rep2_id uuid;
  v_out bigint;
BEGIN
  IF (SELECT count(*) FROM public.notification_preferences WHERE user_id = 'f1a00000-0000-0000-0000-000000000002') <> 0 THEN
    RAISE EXCEPTION 'FAIL [SAME_FLAT_PREF_LEAK]';
  END IF;

  -- Rahul repays ₹200: repayment & outstanding still succeed even though Devant disabled notification
  v_rep2_id := public.create_personal_repayment(v_flat, v_rahul, v_devant, 20000, 'Pref off repay');
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 40000 THEN RAISE EXCEPTION 'FAIL [PREF_AFFECTED_ACCOUNTING]: %', v_out; END IF;

  -- Verify no notification was emitted for v_rep2_id
  RESET ROLE;
  IF (SELECT count(*) FROM public.notifications WHERE entity_id = v_rep2_id) <> 0 THEN
    RAISE EXCEPTION 'FAIL [PREF_SUPPRESSION]';
  END IF;

  RAISE NOTICE 'PASS [6_PREFERENCES_SECURITY_AND_INDEPENDENCE]';
END $$;

ROLLBACK;
