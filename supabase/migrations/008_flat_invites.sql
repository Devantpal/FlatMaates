-- 008_flat_invites.sql
-- Phase 2: Flat description, secure hashed invite codes, and brute-force rate-limit tracking.

ALTER TABLE public.flats
  ADD COLUMN IF NOT EXISTS description text;

CREATE TYPE public.invite_status AS ENUM ('ACTIVE', 'EXPIRED', 'REVOKED', 'EXHAUSTED');

CREATE TABLE public.flat_invites (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  code_hash text NOT NULL UNIQUE,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  expires_at timestamptz NOT NULL,
  max_uses integer NOT NULL DEFAULT 10 CHECK (max_uses >= 1 AND max_uses <= 100),
  used_count integer NOT NULL DEFAULT 0 CHECK (used_count >= 0 AND used_count <= max_uses),
  status public.invite_status NOT NULL DEFAULT 'ACTIVE',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_flat_invites_flat_status ON public.flat_invites(flat_id, status);
CREATE INDEX idx_flat_invites_expires_at ON public.flat_invites(expires_at);

CREATE TRIGGER trg_flat_invites_updated_at
  BEFORE UPDATE ON public.flat_invites
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_flat_invites_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'flat_invites.flat_id is immutable';
  END IF;
  IF NEW.code_hash IS DISTINCT FROM OLD.code_hash THEN
    RAISE EXCEPTION 'flat_invites.code_hash is immutable';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'flat_invites.created_by is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_flat_invites_immutable_fields
  BEFORE UPDATE ON public.flat_invites
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_flat_invites_immutable_update();

-- Server-side brute-force protection state for join_flat_with_invite.
CREATE TABLE public.invite_join_attempts (
  user_id uuid PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  failed_attempts integer NOT NULL DEFAULT 0 CHECK (failed_attempts >= 0),
  window_started_at timestamptz NOT NULL DEFAULT now(),
  locked_until timestamptz
);
