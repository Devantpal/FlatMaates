-- 004_flat_members.sql
-- Phase 1: Flat membership & role model.
-- Distinguishes membership status (ACTIVE, LEFT) from temporary absence (member_presence).

CREATE TYPE public.flat_role AS ENUM ('OWNER', 'ADMIN', 'MEMBER');
CREATE TYPE public.membership_status AS ENUM ('ACTIVE', 'LEFT');

CREATE TABLE public.flat_members (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  role public.flat_role NOT NULL DEFAULT 'MEMBER',
  status public.membership_status NOT NULL DEFAULT 'ACTIVE',
  joined_at timestamptz NOT NULL DEFAULT now(),
  left_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_flat_members_left_after_joined
    CHECK (left_at IS NULL OR left_at >= joined_at),
  CONSTRAINT chk_flat_members_left_status
    CHECK (
      (status = 'ACTIVE' AND left_at IS NULL) OR
      (status = 'LEFT' AND left_at IS NOT NULL)
    )
);

-- A user can have at most one ACTIVE membership per flat, while preserving historical LEFT rows.
CREATE UNIQUE INDEX uq_flat_members_active
  ON public.flat_members(flat_id, user_id)
  WHERE status = 'ACTIVE';

-- Access pattern indexes:
-- 1. List members of a flat
CREATE INDEX idx_flat_members_flat_id ON public.flat_members(flat_id);
-- 2. List flats a user belongs to
CREATE INDEX idx_flat_members_user_id ON public.flat_members(user_id);
-- 3. RLS membership & role lookups
CREATE INDEX idx_flat_members_flat_user_status ON public.flat_members(flat_id, user_id, status);

CREATE TRIGGER trg_flat_members_updated_at
  BEFORE UPDATE ON public.flat_members
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE OR REPLACE FUNCTION public.prevent_flat_members_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'flat_members.flat_id is immutable';
  END IF;
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'flat_members.user_id is immutable';
  END IF;
  IF NEW.joined_at IS DISTINCT FROM OLD.joined_at THEN
    RAISE EXCEPTION 'flat_members.joined_at is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_flat_members_immutable_fields
  BEFORE UPDATE ON public.flat_members
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_flat_members_immutable_update();

-- Prevent removing, demoting, or leaving as the last ACTIVE OWNER of an ACTIVE flat.
-- SECURITY DEFINER justification: must serialize on parent flat row and count all
-- ACTIVE OWNERs regardless of caller RLS visibility.
CREATE OR REPLACE FUNCTION public.prevent_last_owner_removal()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_flat_status public.flat_status;
  v_other_owners int;
  v_losing_owner boolean := false;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_losing_owner := (OLD.role = 'OWNER' AND OLD.status = 'ACTIVE');
  ELSIF TG_OP = 'UPDATE' THEN
    v_losing_owner := (
      OLD.role = 'OWNER'
      AND OLD.status = 'ACTIVE'
      AND (NEW.role <> 'OWNER' OR NEW.status <> 'ACTIVE')
    );
  END IF;

  IF NOT v_losing_owner THEN
    IF TG_OP = 'DELETE' THEN
      RETURN OLD;
    END IF;
    RETURN NEW;
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = OLD.flat_id
  FOR UPDATE;

  IF v_flat_status = 'ACTIVE' THEN
    SELECT count(*) INTO v_other_owners
    FROM public.flat_members fm
    WHERE fm.flat_id = OLD.flat_id
      AND fm.role = 'OWNER'
      AND fm.status = 'ACTIVE'
      AND fm.id <> OLD.id;

    IF v_other_owners = 0 THEN
      RAISE EXCEPTION 'Cannot remove or demote the last ACTIVE OWNER of an ACTIVE flat';
    END IF;
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.prevent_last_owner_removal() FROM PUBLIC;

CREATE TRIGGER trg_flat_members_protect_last_owner
  BEFORE UPDATE OR DELETE ON public.flat_members
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_last_owner_removal();
