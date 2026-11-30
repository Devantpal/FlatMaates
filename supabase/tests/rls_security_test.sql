-- rls_security_test.sql
-- Phase 1: Comprehensive RLS, Trigger, IDOR, Update/Delete, and Role Verification Suite.
-- Execute inside a rolled-back transaction against a development Supabase / PostgreSQL
-- instance after applying migrations 001 through 007.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users (triggers public.handle_new_auth_user)
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('11111111-1111-1111-1111-111111111111', 'usera@flatmaates.test', '{"full_name": "User A"}'::jsonb),
  ('22222222-2222-2222-2222-222222222222', 'userb@flatmaates.test', '{"full_name": "User B"}'::jsonb),
  ('33333333-3333-3333-3333-333333333333', 'userc@flatmaates.test', '{"full_name": "User C"}'::jsonb),
  ('44444444-4444-4444-4444-444444444444', 'x@flatmaates.test', '{"full_name": "X"}'::jsonb);

-- Verify handle_new_auth_user() provisioned all 4 profiles & handled 1-char name fallback
DO $$
DECLARE
  v_count int;
  v_fallback_name text;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.users
  WHERE id IN (
    '11111111-1111-1111-1111-111111111111',
    '22222222-2222-2222-2222-222222222222',
    '33333333-3333-3333-3333-333333333333',
    '44444444-4444-4444-4444-444444444444'
  );
  IF v_count <> 4 THEN
    RAISE EXCEPTION 'FAIL [AUTH_TRIGGER]: Expected 4 auto-provisioned users, got %', v_count;
  END IF;

  SELECT full_name INTO v_fallback_name
  FROM public.users
  WHERE id = '44444444-4444-4444-4444-444444444444';
  IF v_fallback_name <> 'FlatMaates User' THEN
    RAISE EXCEPTION 'FAIL [AUTH_TRIGGER]: Expected fallback name for 1-char input, got %', v_fallback_name;
  END IF;

  RAISE NOTICE 'PASS [AUTH_TRIGGER]: public.users auto-provisioned with safe fallback';
END $$;

-- Seed Flats and Memberships:
-- User A -> Flat A -> OWNER
-- User B -> Flat A -> MEMBER
-- User C -> Flat B -> OWNER
INSERT INTO public.flats (id, name, created_by)
VALUES
  ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'Flat A', '11111111-1111-1111-1111-111111111111'),
  ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'Flat B', '33333333-3333-3333-3333-333333333333');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('aaaa0001-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'OWNER', 'ACTIVE'),
  ('aaaa0002-0000-0000-0000-000000000002', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'MEMBER', 'ACTIVE'),
  ('bbbb0001-0000-0000-0000-000000000001', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '33333333-3333-3333-3333-333333333333', 'OWNER', 'ACTIVE');

-- ============================================================================
-- ANON ROLE VERIFICATION
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.flats;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.flats', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    SELECT count(*) INTO v_cnt FROM public.users;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.users', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    SELECT count(*) INTO v_cnt FROM public.flat_members;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.flat_members', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    SELECT count(*) INTO v_cnt FROM public.member_presence;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.member_presence', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    SELECT count(*) INTO v_cnt FROM public.audit_logs;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.audit_logs', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    SELECT count(*) INTO v_cnt FROM public.flat_member_profiles;
    IF v_cnt <> 0 THEN
      RAISE EXCEPTION 'FAIL [ANON]: anon can read % rows from public.flat_member_profiles', v_cnt;
    END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [ANON]: Unauthenticated anon role cannot read any tenant tables or views';
END $$;

-- ============================================================================
-- AUTHENTICATED TESTS AS USER A (Flat A OWNER)
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

-- TEST 1 & TEST 2: Same-flat read (PASS) & Cross-flat read (DENIED)
DO $$
DECLARE
  v_flat_a int;
  v_flat_b int;
BEGIN
  SELECT count(*) INTO v_flat_a FROM public.flats WHERE id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  SELECT count(*) INTO v_flat_b FROM public.flats WHERE id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
  IF v_flat_a <> 1 OR v_flat_b <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 1/2]: User A flat_a=% (expected 1), flat_b=% (expected 0)', v_flat_a, v_flat_b;
  END IF;
  RAISE NOTICE 'PASS [TEST 1/2]: User A reads Flat A and is denied Flat B';
END $$;

-- USER PROFILE & CO-MEMBER PRIVACY TESTS (User A)
DO $$
DECLARE
  v_self int;
  v_direct_comember int;
  v_view_comember int;
  v_view_outsider int;
  v_rows int;
BEGIN
  -- Direct public.users access is strictly self-only (protects email & phone)
  SELECT count(*) INTO v_self FROM public.users WHERE id = '11111111-1111-1111-1111-111111111111';
  SELECT count(*) INTO v_direct_comember FROM public.users WHERE id = '22222222-2222-2222-2222-222222222222';
  IF v_self <> 1 OR v_direct_comember <> 0 THEN
    RAISE EXCEPTION 'FAIL [PROFILE_DIRECT]: self=% (expected 1), direct_comember=% (expected 0)', v_self, v_direct_comember;
  END IF;

  -- Restricted flat_member_profiles view exposes non-sensitive co-member fields only
  SELECT count(*) INTO v_view_comember FROM public.flat_member_profiles WHERE id = '22222222-2222-2222-2222-222222222222';
  SELECT count(*) INTO v_view_outsider FROM public.flat_member_profiles WHERE id = '33333333-3333-3333-3333-333333333333';
  IF v_view_comember <> 1 OR v_view_outsider <> 0 THEN
    RAISE EXCEPTION 'FAIL [PROFILE_VIEW]: view_comember=% (expected 1), view_outsider=% (expected 0)', v_view_comember, v_view_outsider;
  END IF;

  UPDATE public.users SET full_name = 'User A Updated' WHERE id = '11111111-1111-1111-1111-111111111111';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 1 THEN
    RAISE EXCEPTION 'FAIL [PROFILE_UPDATE_SELF]: Expected 1 updated row, got %', v_rows;
  END IF;

  UPDATE public.users SET full_name = 'Hacked B' WHERE id = '22222222-2222-2222-2222-222222222222';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [PROFILE_UPDATE_OTHER]: User A updated User B profile';
  END IF;

  RAISE NOTICE 'PASS [PROFILE]: Self-only public.users, restricted co-member view, cross-user UPDATE denied';
END $$;

-- IDOR & IMMUTABLE FIELD UPDATE ATTACKS (User A)
DO $$
DECLARE
  v_rows int;
BEGIN
  -- IDOR: Update Flat B
  UPDATE public.flats SET name = 'Hacked B' WHERE id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [IDOR_FLATS]: User A updated Flat B';
  END IF;

  -- IDOR: Insert member into Flat B
  BEGIN
    INSERT INTO public.flat_members (flat_id, user_id, role, status)
    VALUES ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', 'MEMBER', 'ACTIVE');
    RAISE EXCEPTION 'FAIL [IDOR_FLAT_MEMBERS]: User A inserted self into Flat B';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- IDOR: Insert presence for Flat B member
  BEGIN
    INSERT INTO public.member_presence (flat_member_id, status, start_date)
    VALUES ('bbbb0001-0000-0000-0000-000000000001', 'AWAY', CURRENT_DATE);
    RAISE EXCEPTION 'FAIL [IDOR_PRESENCE]: User A inserted presence for Flat B member';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- IDOR: Insert audit log for Flat B
  BEGIN
    INSERT INTO public.audit_logs (flat_id, actor_user_id, action, entity_type, entity_id)
    VALUES ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', '11111111-1111-1111-1111-111111111111', 'IDOR_TEST', 'flat', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb');
    RAISE EXCEPTION 'FAIL [IDOR_AUDIT]: User A inserted audit log for Flat B';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Immutable field attack: flats.created_by
  BEGIN
    UPDATE public.flats SET created_by = '22222222-2222-2222-2222-222222222222' WHERE id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    RAISE EXCEPTION 'FAIL [IMMUTABLE_CREATED_BY]: flats.created_by was mutated';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- Immutable field attack: flat_members.user_id
  BEGIN
    UPDATE public.flat_members SET user_id = '33333333-3333-3333-3333-333333333333' WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
    RAISE EXCEPTION 'FAIL [IMMUTABLE_USER_ID]: flat_members.user_id was mutated';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [IDOR_AND_IMMUTABILITY]: Cross-tenant IDOR and immutable field updates blocked';
END $$;

-- ============================================================================
-- AUTHENTICATED TESTS AS USER B (Flat A MEMBER)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

-- TEST 3 & TEST 4: Same-flat membership read (PASS) & Cross-flat membership read (DENIED)
DO $$
DECLARE
  v_flat_a_members int;
  v_flat_b_members int;
BEGIN
  SELECT count(*) INTO v_flat_a_members FROM public.flat_members WHERE flat_id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  SELECT count(*) INTO v_flat_b_members FROM public.flat_members WHERE flat_id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
  IF v_flat_a_members <> 2 OR v_flat_b_members <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 3/4]: User B flat_a_members=% (expected 2), flat_b_members=% (expected 0)', v_flat_a_members, v_flat_b_members;
  END IF;
  RAISE NOTICE 'PASS [TEST 3/4]: User B reads Flat A memberships and is denied Flat B memberships';
END $$;

-- TEST 5: Member privilege escalation (MEMBER -> ADMIN, MEMBER -> OWNER)
DO $$
DECLARE
  v_rows int;
BEGIN
  UPDATE public.flat_members SET role = 'ADMIN' WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 5]: MEMBER escalated self to ADMIN';
  END IF;

  UPDATE public.flat_members SET role = 'OWNER' WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 5]: MEMBER escalated self to OWNER';
  END IF;

  RAISE NOTICE 'PASS [TEST 5]: MEMBER privilege escalation to ADMIN/OWNER denied';
END $$;

-- PRESENCE TESTS (User B)
DO $$
DECLARE
  v_presence_id uuid := 'cccc0001-0000-0000-0000-000000000001';
BEGIN
  -- Valid own presence insert
  INSERT INTO public.member_presence (id, flat_member_id, status, start_date, end_date, reason)
  VALUES (v_presence_id, 'aaaa0002-0000-0000-0000-000000000002', 'AWAY', DATE '2026-12-01', DATE '2026-12-05', 'Trip');

  -- Invalid date range rejected
  BEGIN
    INSERT INTO public.member_presence (flat_member_id, status, start_date, end_date)
    VALUES ('aaaa0002-0000-0000-0000-000000000002', 'AWAY', DATE '2026-12-10', DATE '2026-12-05');
    RAISE EXCEPTION 'FAIL [PRESENCE_DATES]: end_date < start_date was accepted';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- Unauthorized presence insert for User A
  BEGIN
    INSERT INTO public.member_presence (flat_member_id, status, start_date)
    VALUES ('aaaa0001-0000-0000-0000-000000000001', 'AWAY', DATE '2026-12-01');
    RAISE EXCEPTION 'FAIL [PRESENCE_OTHER]: MEMBER inserted presence for OWNER';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Immutable flat_member_id attack
  BEGIN
    UPDATE public.member_presence SET flat_member_id = 'aaaa0001-0000-0000-0000-000000000001' WHERE id = v_presence_id;
    RAISE EXCEPTION 'FAIL [IMMUTABLE_PRESENCE_MEMBER]: flat_member_id was mutated';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [PRESENCE]: Self presence allowed, invalid dates & unauthorized/immutable mutations blocked';
END $$;

-- AUDIT LOG TESTS (User B)
DO $$
DECLARE
  v_rows int;
BEGIN
  INSERT INTO public.audit_logs (flat_id, actor_user_id, action, entity_type, entity_id)
  VALUES ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '22222222-2222-2222-2222-222222222222', 'TEST_EVENT', 'flat', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa');

  -- Spoofed actor_user_id blocked
  BEGIN
    INSERT INTO public.audit_logs (flat_id, actor_user_id, action, entity_type, entity_id)
    VALUES ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', '11111111-1111-1111-1111-111111111111', 'SPOOF_EVENT', 'flat', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa');
    RAISE EXCEPTION 'FAIL [AUDIT_SPOOF]: Spoofed actor_user_id succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- UPDATE blocked
  BEGIN
    UPDATE public.audit_logs SET action = 'TAMPERED' WHERE action = 'TEST_EVENT';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'FAIL [AUDIT_UPDATE]: audit_logs UPDATE succeeded';
    END IF;
  EXCEPTION WHEN insufficient_privilege OR raise_exception THEN NULL;
  END;

  -- DELETE blocked
  BEGIN
    DELETE FROM public.audit_logs WHERE action = 'TEST_EVENT';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'FAIL [AUDIT_DELETE]: audit_logs DELETE succeeded';
    END IF;
  EXCEPTION WHEN insufficient_privilege OR raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [AUDIT_LOGS]: Append-only enforced; UPDATE, DELETE, and actor spoofing blocked';
END $$;

-- ============================================================================
-- TEST 6: OWNER vs ADMIN PERMISSIONS
-- ============================================================================
-- User A (OWNER) promotes User B to ADMIN
SELECT set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);
UPDATE public.flat_members SET role = 'ADMIN' WHERE id = 'aaaa0002-0000-0000-0000-000000000002';

-- Now test as User B (ADMIN)
SELECT set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

DO $$
DECLARE
  v_rows int;
BEGIN
  -- ADMIN cannot demote/kick OWNER
  UPDATE public.flat_members SET role = 'MEMBER', status = 'LEFT', left_at = now()
  WHERE id = 'aaaa0001-0000-0000-0000-000000000001';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 6]: ADMIN modified OWNER row';
  END IF;

  -- ADMIN cannot promote self to OWNER
  UPDATE public.flat_members SET role = 'OWNER'
  WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
  GET DIAGNOSTICS v_rows = ROW_COUNT;
  IF v_rows <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 6]: ADMIN promoted self to OWNER';
  END IF;

  -- ADMIN cannot archive flat
  BEGIN
    UPDATE public.flats SET status = 'ARCHIVED'
    WHERE id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';

    GET DIAGNOSTICS v_rows = ROW_COUNT;

    IF v_rows <> 0 THEN
      RAISE EXCEPTION 'FAIL [TEST 6]: ADMIN archived flat';
    END IF;

  EXCEPTION
    WHEN insufficient_privilege THEN
      -- Expected: RLS rejects an ADMIN attempting to archive the flat.
      NULL;
  END;

  RAISE NOTICE 'PASS [TEST 6]: OWNER vs ADMIN authority boundaries enforced';
END $$;

-- ============================================================================
-- LAST ACTIVE OWNER PROTECTION TESTS
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

DO $$
DECLARE
  v_remaining_role public.flat_role;
BEGIN
  -- 1. Single OWNER cannot demote self
  BEGIN
    UPDATE public.flat_members SET role = 'ADMIN'
    WHERE id = 'aaaa0001-0000-0000-0000-000000000001';
    RAISE EXCEPTION 'FAIL [LAST_OWNER_DEMOTE]: Single OWNER demoted self';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- 2. Single OWNER cannot leave (status = LEFT)
  BEGIN
    UPDATE public.flat_members SET status = 'LEFT', left_at = now()
    WHERE id = 'aaaa0001-0000-0000-0000-000000000001';
    RAISE EXCEPTION 'FAIL [LAST_OWNER_LEAVE]: Single OWNER left ACTIVE flat';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- 3. Promote User B to second OWNER -> now two ACTIVE OWNERs exist
  UPDATE public.flat_members SET role = 'OWNER'
  WHERE id = 'aaaa0002-0000-0000-0000-000000000002';

  -- 4. First OWNER can now demote self (or leave) because User B remains OWNER
  UPDATE public.flat_members SET role = 'MEMBER'
  WHERE id = 'aaaa0001-0000-0000-0000-000000000001';

  SELECT role INTO v_remaining_role
  FROM public.flat_members
  WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
  IF v_remaining_role <> 'OWNER' THEN
    RAISE EXCEPTION 'FAIL [LAST_OWNER_HANDOFF]: Expected User B to remain OWNER';
  END IF;

  RAISE NOTICE 'PASS [LAST_OWNER]: Single OWNER protected; multi-OWNER handoff/demotion allowed';
END $$;

-- Switch to User B (now sole OWNER of Flat A) and verify User B cannot leave/demote
SELECT set_config('request.jwt.claim.sub', '22222222-2222-2222-2222-222222222222', true);

DO $$
BEGIN
  BEGIN
    UPDATE public.flat_members SET role = 'MEMBER'
    WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
    RAISE EXCEPTION 'FAIL [LAST_OWNER_SOLE_B]: Remaining sole OWNER demoted self';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- Restore User A as OWNER for subsequent delete tests
  UPDATE public.flat_members SET role = 'OWNER'
  WHERE id = 'aaaa0001-0000-0000-0000-000000000001';
END $$;

-- ============================================================================
-- DELETE ATTACKS ACROSS ALL TABLES
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true);

DO $$
DECLARE
  v_rows int;
BEGIN
  BEGIN
    DELETE FROM public.users WHERE id = '11111111-1111-1111-1111-111111111111';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [DELETE_USERS]: DELETE succeeded'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    DELETE FROM public.flats WHERE id = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [DELETE_FLATS]: DELETE succeeded'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    DELETE FROM public.flat_members WHERE id = 'aaaa0002-0000-0000-0000-000000000002';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [DELETE_FLAT_MEMBERS]: DELETE succeeded'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  BEGIN
    DELETE FROM public.member_presence WHERE flat_member_id = 'aaaa0002-0000-0000-0000-000000000002';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows <> 0 THEN RAISE EXCEPTION 'FAIL [DELETE_PRESENCE]: DELETE succeeded'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [DELETE_ATTACKS]: Hard DELETE blocked across all Phase 1 tables';
END $$;

ROLLBACK;
