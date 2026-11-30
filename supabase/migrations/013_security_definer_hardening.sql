-- ============================================================================
-- Phase 1 Security Hardening
-- Harden SECURITY DEFINER helper functions by removing pg_temp from the
-- function search_path.
-- ============================================================================

ALTER FUNCTION public.is_flat_member(uuid, uuid)
  SET search_path = pg_catalog, public;

ALTER FUNCTION public.has_flat_role(uuid, uuid, public.flat_role[])
  SET search_path = pg_catalog, public;