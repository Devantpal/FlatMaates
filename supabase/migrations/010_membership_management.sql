-- 010_membership_management.sql
-- Phase 2: Transactional RPCs for role changes, ownership transfer, leaving, and removing members.

-- 1. Change a member's role (OWNER only; last-OWNER protection enforced by trigger).
CREATE OR REPLACE FUNCTION public.change_member_role(
  p_member_id uuid,
  p_new_role public.flat_role
)
RETURNS public.flat_members
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_target public.flat_members;
  v_updated public.flat_members;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_target
  FROM public.flat_members
  WHERE id = p_member_id
  FOR UPDATE;

  IF v_target.id IS NULL THEN
    RAISE EXCEPTION 'Member not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.has_flat_role(v_target.flat_id, v_user_id, ARRAY['OWNER']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER can change member roles' USING ERRCODE = '42501';
  END IF;

  IF v_target.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot change role of a member who has left' USING ERRCODE = 'P0001';
  END IF;

  IF v_target.role = p_new_role THEN
    RETURN v_target;
  END IF;

  UPDATE public.flat_members
  SET role = p_new_role
  WHERE id = v_target.id
  RETURNING * INTO v_updated;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_target.flat_id,
    v_user_id,
    'ROLE_CHANGED',
    'flat_member',
    v_target.id,
    jsonb_build_object('role', v_target.role),
    jsonb_build_object('role', v_updated.role)
  );

  RETURN v_updated;
END;
$$;

-- 2. Atomic ownership transfer: promote target to OWNER, confirm 2+ OWNERs, demote caller to ADMIN.
CREATE OR REPLACE FUNCTION public.transfer_flat_ownership(
  p_flat_id uuid,
  p_target_member_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_flat_status public.flat_status;
  v_caller_member public.flat_members;
  v_target_member public.flat_members;
  v_owner_count integer;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT status INTO v_flat_status
  FROM public.flats
  WHERE id = p_flat_id
  FOR UPDATE;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot transfer ownership of an archived flat' USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_caller_member
  FROM public.flat_members
  WHERE flat_id = p_flat_id
    AND user_id = v_user_id
    AND status = 'ACTIVE'
  FOR UPDATE;

  IF v_caller_member.id IS NULL OR v_caller_member.role <> 'OWNER' THEN
    RAISE EXCEPTION 'Only an ACTIVE OWNER can transfer ownership' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_target_member
  FROM public.flat_members
  WHERE id = p_target_member_id
    AND flat_id = p_flat_id
    AND status = 'ACTIVE'
  FOR UPDATE;

  IF v_target_member.id IS NULL THEN
    RAISE EXCEPTION 'Target member must be an ACTIVE member of this flat' USING ERRCODE = 'P0002';
  END IF;

  IF v_target_member.id = v_caller_member.id THEN
    RAISE EXCEPTION 'Cannot transfer ownership to yourself' USING ERRCODE = '22023';
  END IF;

  -- Step 1: Promote target to OWNER
  UPDATE public.flat_members
  SET role = 'OWNER'
  WHERE id = v_target_member.id;

  -- Step 2: Confirm at least two ACTIVE OWNERs exist before demoting caller
  SELECT count(*) INTO v_owner_count
  FROM public.flat_members
  WHERE flat_id = p_flat_id
    AND role = 'OWNER'
    AND status = 'ACTIVE';

  IF v_owner_count < 2 THEN
    RAISE EXCEPTION 'Ownership transfer invariant failed: second OWNER missing' USING ERRCODE = 'P0001';
  END IF;

  -- Step 3: Demote previous OWNER to ADMIN
  UPDATE public.flat_members
  SET role = 'ADMIN'
  WHERE id = v_caller_member.id;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    p_flat_id,
    v_user_id,
    'OWNER_TRANSFERRED',
    'flat',
    p_flat_id,
    jsonb_build_object('previous_owner_member_id', v_caller_member.id, 'previous_owner_user_id', v_user_id),
    jsonb_build_object('new_owner_member_id', v_target_member.id, 'new_owner_user_id', v_target_member.user_id)
  );
END;
$$;

-- 3. Leave flat voluntarily (transitions ACTIVE -> LEFT; last-OWNER protection enforced by trigger).
CREATE OR REPLACE FUNCTION public.leave_flat(p_flat_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_member public.flat_members;
  v_left_at timestamptz := now();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_member
  FROM public.flat_members
  WHERE flat_id = p_flat_id
    AND user_id = v_user_id
    AND status = 'ACTIVE'
  FOR UPDATE;

  IF v_member.id IS NULL THEN
    RAISE EXCEPTION 'Active membership not found' USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.flat_members
  SET status = 'LEFT',
      left_at = v_left_at
  WHERE id = v_member.id;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    p_flat_id,
    v_user_id,
    'MEMBER_LEFT',
    'flat_member',
    v_member.id,
    jsonb_build_object('status', v_member.status, 'role', v_member.role),
    jsonb_build_object('status', 'LEFT', 'left_at', v_left_at)
  );
END;
$$;

-- 4. Remove a member (OWNER can remove ADMIN/MEMBER; ADMIN can remove MEMBER only).
CREATE OR REPLACE FUNCTION public.remove_member(p_member_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_target public.flat_members;
  v_is_owner boolean;
  v_is_admin boolean;
  v_left_at timestamptz := now();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_target
  FROM public.flat_members
  WHERE id = p_member_id
  FOR UPDATE;

  IF v_target.id IS NULL OR v_target.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Active member not found' USING ERRCODE = 'P0002';
  END IF;

  v_is_owner := public.has_flat_role(v_target.flat_id, v_user_id, ARRAY['OWNER']::public.flat_role[]);
  v_is_admin := public.has_flat_role(v_target.flat_id, v_user_id, ARRAY['ADMIN']::public.flat_role[]);

  IF NOT v_is_owner AND NOT v_is_admin THEN
    RAISE EXCEPTION 'Insufficient permissions to remove member' USING ERRCODE = '42501';
  END IF;

  IF v_is_admin AND NOT v_is_owner AND v_target.role <> 'MEMBER' THEN
    RAISE EXCEPTION 'ADMIN can only remove MEMBERs' USING ERRCODE = '42501';
  END IF;

  UPDATE public.flat_members
  SET status = 'LEFT',
      left_at = v_left_at
  WHERE id = v_target.id;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, before_data, after_data
  )
  VALUES (
    v_target.flat_id,
    v_user_id,
    'MEMBER_REMOVED',
    'flat_member',
    v_target.id,
    jsonb_build_object('status', v_target.status, 'role', v_target.role, 'user_id', v_target.user_id),
    jsonb_build_object('status', 'LEFT', 'left_at', v_left_at)
  );
END;
$$;

REVOKE ALL ON FUNCTION public.change_member_role(uuid, public.flat_role) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.transfer_flat_ownership(uuid, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.leave_flat(uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.remove_member(uuid) FROM PUBLIC;

GRANT EXECUTE ON FUNCTION public.change_member_role(uuid, public.flat_role) TO authenticated;
GRANT EXECUTE ON FUNCTION public.transfer_flat_ownership(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.leave_flat(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.remove_member(uuid) TO authenticated;
