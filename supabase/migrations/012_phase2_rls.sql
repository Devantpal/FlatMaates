-- 012_phase2_rls.sql
-- Phase 2: RLS policies for flat_invites and invite_join_attempts.

ALTER TABLE public.flat_invites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.invite_join_attempts ENABLE ROW LEVEL SECURITY;

-- Never expose code_hash to clients (column-level privilege restriction).
REVOKE ALL ON public.flat_invites FROM PUBLIC, anon, authenticated;
GRANT SELECT (
  id,
  flat_id,
  created_by,
  expires_at,
  max_uses,
  used_count,
  status,
  created_at,
  updated_at
) ON public.flat_invites TO authenticated;

-- Only OWNER or ADMIN of the flat can view invite metadata (excluding code_hash).
CREATE POLICY flat_invites_select_admin
  ON public.flat_invites
  FOR SELECT
  TO authenticated
  USING (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
  );

-- Direct client INSERT/UPDATE/DELETE on flat_invites is intentionally omitted;
-- invites are managed exclusively via create_flat_invite, revoke_flat_invite, and join_flat_with_invite.

-- invite_join_attempts is strictly internal to SECURITY DEFINER RPCs.
REVOKE ALL ON public.invite_join_attempts FROM PUBLIC, anon, authenticated;
