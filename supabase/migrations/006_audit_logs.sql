-- 006_audit_logs.sql
-- Phase 1: Immutable audit trail for tenant, membership, and future financial events.

CREATE TABLE public.audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid REFERENCES public.flats(id) ON DELETE RESTRICT,
  actor_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  action text NOT NULL CHECK (char_length(trim(action)) > 0),
  entity_type text NOT NULL CHECK (char_length(trim(entity_type)) > 0),
  entity_id uuid NOT NULL,
  before_data jsonb,
  after_data jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- Query audit timeline per flat and per actor.
CREATE INDEX idx_audit_logs_flat_created ON public.audit_logs(flat_id, created_at DESC);
CREATE INDEX idx_audit_logs_actor_user ON public.audit_logs(actor_user_id);

-- Enforce append-only immutability at the database engine level.
CREATE OR REPLACE FUNCTION public.prevent_audit_log_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public, pg_temp
AS $$
BEGIN
  RAISE EXCEPTION 'audit_logs is append-only; UPDATE and DELETE are forbidden';
END;
$$;

CREATE TRIGGER trg_audit_logs_no_update
  BEFORE UPDATE ON public.audit_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_audit_log_mutation();

CREATE TRIGGER trg_audit_logs_no_delete
  BEFORE DELETE ON public.audit_logs
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_audit_log_mutation();
