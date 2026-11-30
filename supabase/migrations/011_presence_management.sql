-- 011_presence_management.sql
-- Phase 2: Transactional RPC for recording member presence with audit logging.

CREATE OR REPLACE FUNCTION public.set_member_presence(
  p_flat_member_id uuid,
  p_status public.presence_status,
  p_start_date date,
  p_end_date date DEFAULT NULL,
  p_reason text DEFAULT NULL
)
RETURNS public.member_presence
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_member public.flat_members;
  v_flat_status public.flat_status;
  v_presence public.member_presence;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_member
  FROM public.flat_members
  WHERE id = p_flat_member_id;

  IF v_member.id IS NULL OR v_member.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Active flat member not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT status INTO v_flat_status
  FROM public.flats
  WHERE id = v_member.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot update presence for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF v_member.user_id <> v_user_id
     AND NOT public.has_flat_role(v_member.flat_id, v_user_id, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Not authorized to update presence for this member' USING ERRCODE = '42501';
  END IF;

  IF p_end_date IS NOT NULL AND p_end_date < p_start_date THEN
    RAISE EXCEPTION 'End date cannot be earlier than start date' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.member_presence (
    flat_member_id,
    status,
    start_date,
    end_date,
    reason
  )
  VALUES (
    p_flat_member_id,
    p_status,
    p_start_date,
    p_end_date,
    NULLIF(trim(COALESCE(p_reason, '')), '')
  )
  RETURNING * INTO v_presence;

  INSERT INTO public.audit_logs (
    flat_id, actor_user_id, action, entity_type, entity_id, after_data
  )
  VALUES (
    v_member.flat_id,
    v_user_id,
    'PRESENCE_CHANGED',
    'member_presence',
    v_presence.id,
    jsonb_build_object(
      'flat_member_id', v_presence.flat_member_id,
      'status', v_presence.status,
      'start_date', v_presence.start_date,
      'end_date', v_presence.end_date
    )
  );

  RETURN v_presence;
END;
$$;

REVOKE ALL ON FUNCTION public.set_member_presence(uuid, public.presence_status, date, date, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.set_member_presence(uuid, public.presence_status, date, date, text) TO authenticated;
