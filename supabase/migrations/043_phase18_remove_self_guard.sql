-- ============================================================================
-- Migration 043: Phase 18 Security Hardening — Explicit Self-Removal Guard
-- ============================================================================
-- Ensures an OWNER or ADMIN cannot call remove_member_with_reason() / remove_member()
-- on their own membership row (even if multiple owners exist); self-exit must
-- go through leave_flat() which enforces last-owner protection and logs MEMBER_LEFT.

CREATE OR REPLACE FUNCTION public.remove_member_with_reason(
  p_member_id uuid,
  p_reason text DEFAULT NULL
)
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
  v_clean_reason text := NULLIF(trim(COALESCE(p_reason, '')), '');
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

  IF v_target.user_id = v_user_id THEN
    RAISE EXCEPTION 'Cannot remove yourself; use leave_flat()' USING ERRCODE = '42501';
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
    jsonb_build_object('status', 'LEFT', 'left_at', v_left_at, 'reason', v_clean_reason)
  );
END;
$$;
