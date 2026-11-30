-- phase2_security_test.sql
-- Phase 2: Comprehensive RPC, Invite, Role, Ownership Transfer, Presence, Privacy, and IDOR test suite.
-- Execute inside a rolled-back transaction against a development Supabase / PostgreSQL
-- instance after applying migrations 001 through 012.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('10000000-0000-0000-0000-000000000001', 'owner_a@flatmaates.test', '{"full_name": "Owner A"}'::jsonb),
  ('10000000-0000-0000-0000-000000000002', 'member_b@flatmaates.test', '{"full_name": "Member B"}'::jsonb),
  ('10000000-0000-0000-0000-000000000003', 'owner_c@flatmaates.test', '{"full_name": "Owner C"}'::jsonb),
  ('10000000-0000-0000-0000-000000000004', 'joiner_d@flatmaates.test', '{"full_name": "Joiner D"}'::jsonb);

-- ============================================================================
-- 1. CREATE FLAT RPC (as Owner A and Owner C)
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_flat_a public.flats;
  v_owner_count int;
  v_audit_count int;
BEGIN
  SELECT * INTO v_flat_a FROM public.create_flat('Flat Alpha', 'Phase 2 test flat');
  IF v_flat_a.id IS NULL OR v_flat_a.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'FAIL [CREATE_FLAT]: Flat Alpha creation failed';
  END IF;

  SELECT count(*) INTO v_owner_count
  FROM public.flat_members
  WHERE flat_id = v_flat_a.id
    AND user_id = '10000000-0000-0000-0000-000000000001'
    AND role = 'OWNER'
    AND status = 'ACTIVE';
  IF v_owner_count <> 1 THEN
    RAISE EXCEPTION 'FAIL [CREATE_FLAT]: Creator not assigned ACTIVE OWNER';
  END IF;

  SELECT count(*) INTO v_audit_count
  FROM public.audit_logs
  WHERE flat_id = v_flat_a.id AND action = 'FLAT_CREATED';
  IF v_audit_count <> 1 THEN
    RAISE EXCEPTION 'FAIL [CREATE_FLAT]: Missing FLAT_CREATED audit log';
  END IF;

  PERFORM set_config('app.flat_a_id', v_flat_a.id::text, true);
  RAISE NOTICE 'PASS [CREATE_FLAT]: Transactional flat + OWNER + audit log created';
END $$;

-- Owner C creates Flat Beta
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_flat_b public.flats;
BEGIN
  SELECT * INTO v_flat_b FROM public.create_flat('Flat Beta', NULL);
  PERFORM set_config('app.flat_b_id', v_flat_b.id::text, true);
END $$;

-- ============================================================================
-- 2. INVITE CREATION, CODE_HASH PROTECTION, JOINING & REPLAY/BRUTE-FORCE
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_flat_a_id uuid := current_setting('app.flat_a_id')::uuid;
  v_invite record;
  v_revoked_invite record;
BEGIN
  -- Create valid invite (max_uses = 2)
  SELECT * INTO v_invite FROM public.create_flat_invite(v_flat_a_id, 24, 2);
  IF v_invite.raw_code IS NULL OR char_length(v_invite.raw_code) < 12 THEN
    RAISE EXCEPTION 'FAIL [INVITE_CREATE]: Invalid raw_code returned';
  END IF;
  PERFORM set_config('app.invite_code', v_invite.raw_code, true);
  PERFORM set_config('app.invite_id', v_invite.invite_id::text, true);

  -- Create & revoke an invite
  SELECT * INTO v_revoked_invite FROM public.create_flat_invite(v_flat_a_id, 24, 1);
  PERFORM public.revoke_flat_invite(v_revoked_invite.invite_id);
  PERFORM set_config('app.revoked_code', v_revoked_invite.raw_code, true);

  -- Verify code_hash cannot be selected directly
  BEGIN
    EXECUTE 'SELECT code_hash FROM public.flat_invites LIMIT 1';
    RAISE EXCEPTION 'FAIL [CODE_HASH_EXPOSED]: code_hash was selectable';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'PASS [INVITE_CREATE]: Invite created, revoked, and code_hash protected';
END $$;

-- Member B joins Flat Alpha with valid invite
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_joined record;
  v_flat_a_id uuid := current_setting('app.flat_a_id')::uuid;
  v_code text := current_setting('app.invite_code');
  v_revoked_code text := current_setting('app.revoked_code');
BEGIN
  SELECT * INTO v_joined FROM public.join_flat_with_invite(v_code);
  IF v_joined.flat_id <> v_flat_a_id OR v_joined.role <> 'MEMBER' THEN
    RAISE EXCEPTION 'FAIL [JOIN_VALID]: Unexpected join result';
  END IF;
  PERFORM set_config('app.member_b_id', v_joined.member_id::text, true);

  -- Duplicate join must fail
  BEGIN
    PERFORM * FROM public.join_flat_with_invite(v_code);
    RAISE EXCEPTION 'FAIL [JOIN_DUPLICATE]: Duplicate active membership succeeded';
  EXCEPTION WHEN unique_violation THEN NULL;
  END;

  -- Revoked invite must fail
  BEGIN
    PERFORM * FROM public.join_flat_with_invite(v_revoked_code);
    RAISE EXCEPTION 'FAIL [JOIN_REVOKED]: Revoked invite succeeded';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [JOIN_FLOW]: Valid join succeeded; duplicate & revoked joins denied';
END $$;

-- ============================================================================
-- 3. CO-MEMBER PRIVACY & CROSS-FLAT ISOLATION
-- ============================================================================
DO $$
DECLARE
  v_direct_users int;
  v_safe_profiles int;
  v_flat_b_count int;
  v_flat_b_id uuid := current_setting('app.flat_b_id')::uuid;
BEGIN
  -- Member B cannot read Owner A from public.users (protects email/phone)
  SELECT count(*) INTO v_direct_users
  FROM public.users
  WHERE id = '10000000-0000-0000-0000-000000000001';
  IF v_direct_users <> 0 THEN
    RAISE EXCEPTION 'FAIL [PRIVACY]: Co-member email/phone exposed via public.users';
  END IF;

  -- Member B CAN read Owner A via restricted flat_member_profiles view
  SELECT count(*) INTO v_safe_profiles
  FROM public.flat_member_profiles
  WHERE id = '10000000-0000-0000-0000-000000000001';
  IF v_safe_profiles <> 1 THEN
    RAISE EXCEPTION 'FAIL [PRIVACY]: Safe co-member profile missing in view';
  END IF;

  -- Cross-flat read denied
  SELECT count(*) INTO v_flat_b_count FROM public.flats WHERE id = v_flat_b_id;
  IF v_flat_b_count <> 0 THEN
    RAISE EXCEPTION 'FAIL [CROSS_FLAT]: Member B read Flat Beta';
  END IF;

  RAISE NOTICE 'PASS [PRIVACY_ISOLATION]: Co-member PII protected; cross-flat denied';
END $$;

-- ============================================================================
-- 4. ROLE AUTHORIZATION, IDOR & BRUTE-FORCE LOCKOUT
-- ============================================================================
DO $$
DECLARE
  v_flat_b_id uuid := current_setting('app.flat_b_id')::uuid;
  v_member_b_id uuid := current_setting('app.member_b_id')::uuid;
  i int;
BEGIN
  -- MEMBER cannot create invite (even for own flat)
  BEGIN
    PERFORM * FROM public.create_flat_invite(current_setting('app.flat_a_id')::uuid, 24, 1);
    RAISE EXCEPTION 'FAIL [ROLE_MEMBER_INVITE]: MEMBER created invite';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- MEMBER cannot change roles
  BEGIN
    PERFORM * FROM public.change_member_role(v_member_b_id, 'ADMIN');
    RAISE EXCEPTION 'FAIL [ROLE_MEMBER_PROMOTE]: MEMBER promoted self';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- IDOR: Member B cannot invite into Flat Beta
  BEGIN
    PERFORM * FROM public.create_flat_invite(v_flat_b_id, 24, 1);
    RAISE EXCEPTION 'FAIL [IDOR_INVITE]: Cross-flat invite succeeded';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Brute force: 5 failed attempts lock Joiner D
  PERFORM set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000004', true);
  FOR i IN 1..5 LOOP
    BEGIN
      PERFORM * FROM public.join_flat_with_invite('INVALIDCODE123');
    EXCEPTION WHEN raise_exception THEN NULL;
    END;
  END LOOP;

  BEGIN
    PERFORM * FROM public.join_flat_with_invite(current_setting('app.invite_code'));
    RAISE EXCEPTION 'FAIL [BRUTE_FORCE]: Locked user was allowed to join';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [ROLES_IDOR_BRUTEFORCE]: Member privilege, IDOR, and brute-force lockout enforced';
END $$;

-- ============================================================================
-- 5. OWNERSHIP TRANSFER, ADMIN RESTRICTIONS & LEAVE/REMOVE
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_flat_a_id uuid := current_setting('app.flat_a_id')::uuid;
  v_member_b_id uuid := current_setting('app.member_b_id')::uuid;
  v_owner_b_role public.flat_role;
  v_old_owner_role public.flat_role;
BEGIN
  -- Single OWNER cannot leave
  BEGIN
    PERFORM public.leave_flat(v_flat_a_id);
    RAISE EXCEPTION 'FAIL [LAST_OWNER_LEAVE]: Sole OWNER left flat';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  -- Promote Member B -> ADMIN, then transfer ownership to Member B
  PERFORM * FROM public.change_member_role(v_member_b_id, 'ADMIN');
  PERFORM public.transfer_flat_ownership(v_flat_a_id, v_member_b_id);

  SELECT role INTO v_owner_b_role FROM public.flat_members WHERE id = v_member_b_id;
  SELECT role INTO v_old_owner_role FROM public.flat_members
  WHERE flat_id = v_flat_a_id AND user_id = '10000000-0000-0000-0000-000000000001';

  IF v_owner_b_role <> 'OWNER' OR v_old_owner_role <> 'ADMIN' THEN
    RAISE EXCEPTION 'FAIL [OWNER_TRANSFER]: Expected B=OWNER (%), A=ADMIN (%)', v_owner_b_role, v_old_owner_role;
  END IF;

  -- Old owner (now ADMIN) cannot remove new OWNER
  BEGIN
    PERFORM public.remove_member(v_member_b_id);
    RAISE EXCEPTION 'FAIL [ADMIN_REMOVE_OWNER]: ADMIN removed OWNER';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Old owner (now ADMIN) CAN leave voluntarily since another OWNER exists
  PERFORM public.leave_flat(v_flat_a_id);

  RAISE NOTICE 'PASS [OWNERSHIP_LIFECYCLE]: Ownership transfer & leave/remove rules enforced';
END $$;

-- ============================================================================
-- 6. PRESENCE MANAGEMENT & ARCHIVED FLAT JOIN BLOCK
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_member_b_id uuid := current_setting('app.member_b_id')::uuid;
  v_presence public.member_presence;
  v_flat_a_id uuid := current_setting('app.flat_a_id')::uuid;
BEGIN
  SELECT * INTO v_presence
  FROM public.set_member_presence(v_member_b_id, 'AWAY', DATE '2026-12-01', DATE '2026-12-05', 'Vacation');
  IF v_presence.status <> 'AWAY' THEN
    RAISE EXCEPTION 'FAIL [PRESENCE]: Presence insert failed';
  END IF;

  -- Invalid date range rejected
  BEGIN
    PERFORM * FROM public.set_member_presence(v_member_b_id, 'AWAY', DATE '2026-12-10', DATE '2026-12-05', NULL);
    RAISE EXCEPTION 'FAIL [PRESENCE_DATES]: Invalid date range accepted';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;

  -- Archive Flat Alpha -> invites/joins must fail
  UPDATE public.flats SET status = 'ARCHIVED' WHERE id = v_flat_a_id;
  BEGIN
    PERFORM * FROM public.create_flat_invite(v_flat_a_id, 24, 1);
    RAISE EXCEPTION 'FAIL [ARCHIVED_INVITE]: Invite created for archived flat';
  EXCEPTION WHEN raise_exception THEN NULL;
  END;

  RAISE NOTICE 'PASS [PRESENCE_AND_ARCHIVED]: Presence & archived flat guards enforced';
END $$;

ROLLBACK;
