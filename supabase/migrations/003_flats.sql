-- 003_flats.sql
-- Phase 1: Flat tenant entity.
-- Invite codes are stored hashed (invite_code_hash) rather than plaintext.

CREATE TYPE public.flat_status AS ENUM ('ACTIVE', 'ARCHIVED');

CREATE TABLE public.flats (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (char_length(trim(name)) >= 2),
  invite_code_hash text UNIQUE,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  status public.flat_status NOT NULL DEFAULT 'ACTIVE',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_flats_created_by ON public.flats(created_by);

CREATE TRIGGER trg_flats_updated_at
  BEFORE UPDATE ON public.flats
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_flats_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'flats.created_by is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_flats_immutable_fields
  BEFORE UPDATE ON public.flats
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_flats_immutable_update();
