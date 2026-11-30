-- 005_member_presence.sql
-- Phase 1: Member presence history with date ranges (ACTIVE, AWAY, LEFT).

CREATE TYPE public.presence_status AS ENUM ('ACTIVE', 'AWAY', 'LEFT');

CREATE TABLE public.member_presence (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  status public.presence_status NOT NULL DEFAULT 'AWAY',
  start_date date NOT NULL,
  end_date date,
  reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_member_presence_date_range
    CHECK (end_date IS NULL OR end_date >= start_date)
);

-- Lookup presence records for a member and filter by overlapping date ranges.
CREATE INDEX idx_member_presence_member_id ON public.member_presence(flat_member_id);
CREATE INDEX idx_member_presence_dates ON public.member_presence(start_date, end_date);

CREATE TRIGGER trg_member_presence_updated_at
  BEFORE UPDATE ON public.member_presence
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_member_presence_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  IF NEW.flat_member_id IS DISTINCT FROM OLD.flat_member_id THEN
    RAISE EXCEPTION 'member_presence.flat_member_id is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_member_presence_immutable_fields
  BEFORE UPDATE ON public.member_presence
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_member_presence_immutable_update();
