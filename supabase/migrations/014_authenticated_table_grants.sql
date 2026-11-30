-- ============================================================================
-- Phase 1/2 Security Fix
-- Grant required table privileges to authenticated.
--
-- RLS remains the authorization boundary. These grants only allow the
-- authenticated role to reach the tables; RLS determines which rows/actions
-- are actually permitted.
-- ============================================================================

-- Users
GRANT SELECT, INSERT, UPDATE
ON public.users
TO authenticated;

-- Flats
GRANT SELECT, INSERT, UPDATE
ON public.flats
TO authenticated;

-- Flat memberships
GRANT SELECT, INSERT, UPDATE
ON public.flat_members
TO authenticated;

-- Member presence
GRANT SELECT, INSERT, UPDATE
ON public.member_presence
TO authenticated;

-- Audit logs
GRANT SELECT, INSERT
ON public.audit_logs
TO authenticated;