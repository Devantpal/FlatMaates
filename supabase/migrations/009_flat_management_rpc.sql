-- 009_flat_management_rpc.sql
-- Phase 2: Transactional RPCs for flat creation, invite creation, invite revocation, and joining.

-- 1. Create a flat and assign the creator as ACTIVE OWNER atomically.
CREATE OR REPLACE FUNCTION public.create_flat(
  p_name text,
  p_description text DEFAULT NULL
)
RETURNS public.flats
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_clean_name text := trim(COALESCE(p_name, ''));
  v_clean_desc text := NULLIF(trim(COALESCE(p_description, '')), '');
  v_flat public.flats;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF char_length(v_clean_name) < 2 THEN
    RAISE EXCEPTION 'Flat name must be at least 2 characters' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.flats (name, description, created_by, status)
  VALUES (v_clean_name, v_clean_desc, v_user_id, 'ACTIVE')
  RETURNING * INTO v_flat;

  INSERT INTO public.flat_members (flat_id, user_id, role, status)
  VALUES (v_flat.id, v_user_id, 'OWNER', 'ACTIVE');

  INSERT INTO public.audit_logs (
    flat_id,
    actor_user_id,
    action,
    entity_type,
    entity_id,
    after_data
  )
  VALUES (
    v_flat.id,
    v_user_id,
    'FLAT_CREATED',
    'flat',
    v_flat.id,
    jsonb_build_object(
      'name', v_flat.name,
      'description', v_flat.description,
      'status', v_flat.status
    )
  );

  RETURN v_flat;
END;
$$;

-- 2. Create a cryptographically strong invite; returns raw_code once, stores only SHA-256 hash.
CREATE OR REPLACE FUNCTION public.create_flat_invite(
  p_flat_id uuid,
  p_expires_in_hours integer DEFAULT 72,
  p_max_uses integer DEFAULT 10
)
RETURNS TABLE (
  invite_id uuid,
  raw_code text,
  expires_at timestamptz,
  max_uses integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_flat_status public.flat_status;
  v_raw_code text;
  v_code_hash text;
  v_expires_at timestamptz;
  v_invite_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT public.has_flat_role(p_flat_id, v_user_id, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can create invites' USING ERRCODE = '42501';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot create invites for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF p_expires_in_hours < 1 OR p_expires_in_hours > 720 THEN
    RAISE EXCEPTION 'Invite expiration must be between 1 and 720 hours' USING ERRCODE = '22023';
  END IF;

  IF p_max_uses < 1 OR p_max_uses > 100 THEN
    RAISE EXCEPTION 'Invite max_uses must be between 1 and 100' USING ERRCODE = '22023';
  END IF;

  v_raw_code := upper(encode(gen_random_bytes(8), 'hex'));
  v_code_hash := encode(digest(v_raw_code, 'sha256'), 'hex');
  v_expires_at := now() + make_interval(hours => p_expires_in_hours);

  INSERT INTO public.flat_invites (
    flat_id,
    code_hash,
    created_by,
    expires_at,
    max_uses,
    used_count,
    status
  )
  VALUES (
    p_flat_id,
    v_code_hash,
    v_user_id,
    v_expires_at,
    p_max_uses,
    0,
    'ACTIVE'
  )
  RETURNING id INTO v_invite_id;

  INSERT INTO public.audit_logs (
    flat_id,
    actor_user_id,
    action,
    entity_type,
    entity_id,
    after_data
  )
  VALUES (
    p_flat_id,
    v_user_id,
    'INVITE_CREATED',
    'flat_invite',
    v_invite_id,
    jsonb_build_object(
      'expires_at', v_expires_at,
      'max_uses', p_max_uses,
      'status', 'ACTIVE'
    )
  );

  RETURN QUERY SELECT v_invite_id, v_raw_code, v_expires_at, p_max_uses;
END;
$$;

-- 3. Revoke an active invite.
CREATE OR REPLACE FUNCTION public.revoke_flat_invite(p_invite_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_invite public.flat_invites;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_invite
  FROM public.flat_invites
  WHERE id = p_invite_id
  FOR UPDATE;

  IF v_invite.id IS NULL THEN
    RAISE EXCEPTION 'Invite not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.has_flat_role(v_invite.flat_id, v_user_id, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can revoke invites' USING ERRCODE = '42501';
  END IF;

  IF v_invite.status = 'ACTIVE' THEN
    UPDATE public.flat_invites
    SET status = 'REVOKED'
    WHERE id = v_invite.id;

    INSERT INTO public.audit_logs (
      flat_id,
      actor_user_id,
      action,
      entity_type,
      entity_id,
      before_data,
      after_data
    )
    VALUES (
      v_invite.flat_id,
      v_user_id,
      'INVITE_REVOKED',
      'flat_invite',
      v_invite.id,
      jsonb_build_object('status', v_invite.status),
      jsonb_build_object('status', 'REVOKED')
    );
  END IF;
END;
$$;

-- Helper for recording failed invite attempts (brute-force protection).
CREATE OR REPLACE FUNCTION public._record_failed_invite_attempt(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_attempt public.invite_join_attempts;
  v_new_count integer;
BEGIN
  INSERT INTO public.invite_join_attempts (user_id, failed_attempts, window_started_at)
  VALUES (p_user_id, 0, now())
  ON CONFLICT (user_id) DO NOTHING;

  SELECT * INTO v_attempt
  FROM public.invite_join_attempts
  WHERE user_id = p_user_id
  FOR UPDATE;

  IF v_attempt.window_started_at < now() - interval '15 minutes' THEN
    v_new_count := 1;
    UPDATE public.invite_join_attempts
    SET failed_attempts = v_new_count,
        window_started_at = now(),
        locked_until = NULL
    WHERE user_id = p_user_id;
  ELSE
    v_new_count := v_attempt.failed_attempts + 1;
    UPDATE public.invite_join_attempts
    SET failed_attempts = v_new_count,
        locked_until = CASE WHEN v_new_count >= 5 THEN now() + interval '15 minutes' ELSE NULL END
    WHERE user_id = p_user_id;
  END IF;
END;
$$;

-- 4. Join an ACTIVE flat using a raw invite code.
CREATE OR REPLACE FUNCTION public.join_flat_with_invite(p_raw_code text)
RETURNS TABLE (
  flat_id uuid,
  flat_name text,
  member_id uuid,
  role public.flat_role
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_locked_until timestamptz;
  v_normalized_code text;
  v_code_hash text;
  v_invite public.flat_invites;
  v_flat public.flats;
  v_member_id uuid;
  v_new_used_count integer;
  v_new_status public.invite_status;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT ija.locked_until INTO v_locked_until
  FROM public.invite_join_attempts ija
  WHERE ija.user_id = v_user_id;

  IF v_locked_until IS NOT NULL AND v_locked_until > now() THEN
    RAISE EXCEPTION 'Too many invalid invite attempts. Please try again later.' USING ERRCODE = 'P0001';
  END IF;

  v_normalized_code := upper(trim(COALESCE(p_raw_code, '')));
  IF char_length(v_normalized_code) < 6 THEN
    PERFORM public._record_failed_invite_attempt(v_user_id);
    RAISE EXCEPTION 'Invalid or expired invite code' USING ERRCODE = 'P0001';
  END IF;

  v_code_hash := encode(digest(v_normalized_code, 'sha256'), 'hex');

  SELECT * INTO v_invite
  FROM public.flat_invites
  WHERE code_hash = v_code_hash
  FOR UPDATE;

  IF v_invite.id IS NULL THEN
    PERFORM public._record_failed_invite_attempt(v_user_id);
    RAISE EXCEPTION 'Invalid or expired invite code' USING ERRCODE = 'P0001';
  END IF;

  IF v_invite.status = 'ACTIVE' AND v_invite.expires_at <= now() THEN
    UPDATE public.flat_invites SET status = 'EXPIRED' WHERE id = v_invite.id;
    PERFORM public._record_failed_invite_attempt(v_user_id);
    RAISE EXCEPTION 'Invalid or expired invite code' USING ERRCODE = 'P0001';
  END IF;

  IF v_invite.status <> 'ACTIVE' OR v_invite.used_count >= v_invite.max_uses THEN
    PERFORM public._record_failed_invite_attempt(v_user_id);
    RAISE EXCEPTION 'Invalid or expired invite code' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_flat
  FROM public.flats
  WHERE id = v_invite.flat_id;

  IF v_flat.id IS NULL OR v_flat.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot join an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF public.is_flat_member(v_flat.id, v_user_id) THEN
    RAISE EXCEPTION 'You are already an active member of this flat' USING ERRCODE = '23505';
  END IF;

  -- Reset brute-force counter on valid join
  DELETE FROM public.invite_join_attempts WHERE user_id = v_user_id;

  INSERT INTO public.flat_members (flat_id, user_id, role, status)
  VALUES (v_flat.id, v_user_id, 'MEMBER', 'ACTIVE')
  RETURNING id INTO v_member_id;

  v_new_used_count := v_invite.used_count + 1;
  v_new_status := CASE
    WHEN v_new_used_count >= v_invite.max_uses THEN 'EXHAUSTED'::public.invite_status
    ELSE 'ACTIVE'::public.invite_status
  END;

  UPDATE public.flat_invites
  SET used_count = v_new_used_count,
      status = v_new_status
  WHERE id = v_invite.id;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_flat.id,
    v_user_id,
    'INVITE_USED',
    'flat_invite',
    v_invite.id,
    jsonb_build_object('used_count', v_invite.used_count, 'status', v_invite.status),
    jsonb_build_object('used_count', v_new_used_count, 'status', v_new_status)
  );

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    v_flat.id,
    v_user_id,
    'MEMBER_JOINED',
    'flat_member',
    v_member_id,
    jsonb_build_object('user_id', v_user_id, 'role', 'MEMBER', 'status', 'ACTIVE')
  );

  RETURN QUERY SELECT v_flat.id, v_flat.name, v_member_id, 'MEMBER'::public.flat_role;
END;
$$;

REVOKE ALL ON FUNCTION public.create_flat(text, text) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_flat_invite(uuid, integer, integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.revoke_flat_invite(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public._record_failed_invite_attempt(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.join_flat_with_invite(text) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.create_flat(text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_flat_invite(uuid, integer, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.revoke_flat_invite(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.join_flat_with_invite(text) TO authenticated;
