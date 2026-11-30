-- 007_rls_policies.sql
-- Phase 1: Row Level Security (RLS) policies and minimal helper functions.

-- Helper: returns TRUE if p_user_id has an ACTIVE membership in p_flat_id.
-- SECURITY DEFINER justification: avoids recursive RLS evaluation on flat_members
-- while strictly scoping to a boolean membership check.
CREATE OR REPLACE FUNCTION public.is_flat_member(p_flat_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.flat_members fm
    WHERE fm.flat_id = p_flat_id
      AND fm.user_id = p_user_id
      AND fm.status = 'ACTIVE'
  );
$$;

-- Helper: returns TRUE if p_user_id has an ACTIVE membership in p_flat_id with one of p_roles.
CREATE OR REPLACE FUNCTION public.has_flat_role(
  p_flat_id uuid,
  p_user_id uuid,
  p_roles public.flat_role[]
)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.flat_members fm
    WHERE fm.flat_id = p_flat_id
      AND fm.user_id = p_user_id
      AND fm.status = 'ACTIVE'
      AND fm.role = ANY(p_roles)
  );
$$;

REVOKE ALL ON FUNCTION public.is_flat_member(uuid, uuid) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.has_flat_role(uuid, uuid, public.flat_role[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_flat_member(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.has_flat_role(uuid, uuid, public.flat_role[]) TO authenticated;

-- Enable RLS on all Phase 1 tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.flats ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.flat_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.member_presence ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- USERS POLICIES & CO-MEMBER PRIVACY VIEW
-- ============================================================================
-- A user can read only their own full profile row (including email and phone).
CREATE POLICY users_select_self
  ON public.users
  FOR SELECT
  TO authenticated
  USING (id = auth.uid());

-- A user can only update their own profile.
CREATE POLICY users_update_self
  ON public.users
  FOR UPDATE
  TO authenticated
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- Restricted co-member profile view: exposes only non-sensitive profile fields
-- (id, full_name, avatar_url, upi_id) to active co-members in shared flats.
-- Never exposes email or phone to other users.
CREATE OR REPLACE VIEW public.flat_member_profiles AS
SELECT
  u.id,
  u.full_name,
  u.avatar_url,
  u.upi_id
FROM public.users u
WHERE u.id = auth.uid()
   OR EXISTS (
     SELECT 1
     FROM public.flat_members fm_self
     JOIN public.flat_members fm_other
       ON fm_self.flat_id = fm_other.flat_id
     WHERE fm_self.user_id = auth.uid()
       AND fm_self.status = 'ACTIVE'
       AND fm_other.user_id = u.id
       AND fm_other.status = 'ACTIVE'
   );

REVOKE ALL ON public.flat_member_profiles FROM PUBLIC;
REVOKE ALL ON public.flat_member_profiles FROM anon;
GRANT SELECT ON public.flat_member_profiles TO authenticated;

-- ============================================================================
-- FLATS POLICIES
-- ============================================================================
-- Only active flat members can read a flat.
CREATE POLICY flats_select_member
  ON public.flats
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(id, auth.uid()));

-- Authenticated users can create a flat only as themselves.
CREATE POLICY flats_insert_creator
  ON public.flats
  FOR INSERT
  TO authenticated
  WITH CHECK (created_by = auth.uid());

-- OWNER can modify flat configuration including archiving;
-- ADMIN can modify flat configuration while keeping status = ACTIVE.
CREATE POLICY flats_update_admin
  ON public.flats
  FOR UPDATE
  TO authenticated
  USING (public.has_flat_role(id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[]))
  WITH CHECK (
    public.has_flat_role(id, auth.uid(), ARRAY['OWNER']::public.flat_role[])
    OR (
      public.has_flat_role(id, auth.uid(), ARRAY['ADMIN']::public.flat_role[])
      AND status = 'ACTIVE'
    )
  );

-- ============================================================================
-- FLAT MEMBERS POLICIES
-- ============================================================================
-- Active members can read membership rows of their own flat.
CREATE POLICY flat_members_select_member
  ON public.flat_members
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

-- OWNER or ADMIN can add new ACTIVE members (never as OWNER);
-- flat creator may insert their own initial ACTIVE OWNER row when creating the flat.
CREATE POLICY flat_members_insert_authorized
  ON public.flat_members
  FOR INSERT
  TO authenticated
  WITH CHECK (
    status = 'ACTIVE'
    AND left_at IS NULL
    AND (
      (
        user_id = auth.uid()
        AND role = 'OWNER'
        AND EXISTS (
          SELECT 1
          FROM public.flats f
          WHERE f.id = flat_id
            AND f.created_by = auth.uid()
        )
      )
      OR (
        public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        AND role = 'MEMBER'
      )
    )
  );

-- Only OWNER can promote/demote roles or manage ADMIN/OWNER rows;
-- ADMIN can only update non-OWNER/non-ADMIN (MEMBER) rows (e.g. status to LEFT),
-- and cannot grant OWNER or ADMIN roles.
CREATE POLICY flat_members_update_authorized
  ON public.flat_members
  FOR UPDATE
  TO authenticated
  USING (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER']::public.flat_role[])
    OR (
      public.has_flat_role(flat_id, auth.uid(), ARRAY['ADMIN']::public.flat_role[])
      AND role = 'MEMBER'
    )
  )
  WITH CHECK (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER']::public.flat_role[])
    OR (
      public.has_flat_role(flat_id, auth.uid(), ARRAY['ADMIN']::public.flat_role[])
      AND role = 'MEMBER'
    )
  );

-- ============================================================================
-- MEMBER PRESENCE POLICIES
-- ============================================================================
-- Active members of the flat can read presence records for members of that flat.
CREATE POLICY member_presence_select_flat_member
  ON public.member_presence
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.flat_members fm
      WHERE fm.id = member_presence.flat_member_id
        AND public.is_flat_member(fm.flat_id, auth.uid())
    )
  );

-- A member can record/update their own presence, or OWNER/ADMIN can manage it.
CREATE POLICY member_presence_insert_self_or_admin
  ON public.member_presence
  FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1
      FROM public.flat_members fm
      WHERE fm.id = member_presence.flat_member_id
        AND fm.status = 'ACTIVE'
        AND (
          fm.user_id = auth.uid()
          OR public.has_flat_role(fm.flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        )
    )
  );

CREATE POLICY member_presence_update_self_or_admin
  ON public.member_presence
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.flat_members fm
      WHERE fm.id = member_presence.flat_member_id
        AND fm.status = 'ACTIVE'
        AND (
          fm.user_id = auth.uid()
          OR public.has_flat_role(fm.flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        )
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1
      FROM public.flat_members fm
      WHERE fm.id = member_presence.flat_member_id
        AND fm.status = 'ACTIVE'
        AND (
          fm.user_id = auth.uid()
          OR public.has_flat_role(fm.flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
        )
    )
  );

-- ============================================================================
-- AUDIT LOGS POLICIES
-- ============================================================================
-- Active flat members can read audit logs for their flat (or their own global events).
CREATE POLICY audit_logs_select_member
  ON public.audit_logs
  FOR SELECT
  TO authenticated
  USING (
    (flat_id IS NOT NULL AND public.is_flat_member(flat_id, auth.uid()))
    OR (flat_id IS NULL AND actor_user_id = auth.uid())
  );

-- Authenticated users can insert audit logs only as themselves for flats they belong to.
-- UPDATE and DELETE are intentionally omitted from RLS AND blocked by DB triggers.
CREATE POLICY audit_logs_insert_actor
  ON public.audit_logs
  FOR INSERT
  TO authenticated
  WITH CHECK (
    actor_user_id = auth.uid()
    AND (flat_id IS NULL OR public.is_flat_member(flat_id, auth.uid()))
  );
