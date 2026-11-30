-- 016_bill_instances.sql
-- Phase 3.2: Monthly bill instances linked to recurring_bills.

CREATE TYPE public.bill_instance_status AS ENUM (
  'PENDING',
  'PAID',
  'OVERDUE',
  'WAIVED'
);

CREATE TABLE public.bill_instances (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  recurring_bill_id uuid NOT NULL REFERENCES public.recurring_bills(id) ON DELETE RESTRICT,
  billing_month date NOT NULL CHECK (billing_month = date_trunc('month', billing_month)::date),
  expected_amount_paise bigint NOT NULL CHECK (expected_amount_paise > 0),
  actual_amount_paise bigint CHECK (actual_amount_paise IS NULL OR actual_amount_paise > 0),
  due_date date NOT NULL,
  status public.bill_instance_status NOT NULL DEFAULT 'PENDING',
  paid_at timestamptz,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_bill_instances_bill_month UNIQUE (recurring_bill_id, billing_month),
  CONSTRAINT chk_bill_instances_paid_consistency CHECK (
    (status = 'PAID' AND paid_at IS NOT NULL)
    OR (status <> 'PAID' AND paid_at IS NULL)
  )
);

CREATE INDEX idx_bill_instances_flat_month
  ON public.bill_instances(flat_id, billing_month DESC);

CREATE INDEX idx_bill_instances_bill_id
  ON public.bill_instances(recurring_bill_id);

-- Maintain updated_at
CREATE TRIGGER trg_bill_instances_updated_at
  BEFORE UPDATE ON public.bill_instances
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Validate parent recurring_bill belongs to the same ACTIVE flat on INSERT
CREATE OR REPLACE FUNCTION public.validate_bill_instance_parent()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_bill_flat_id uuid;
  v_flat_status public.flat_status;
BEGIN
  SELECT rb.flat_id INTO v_bill_flat_id
  FROM public.recurring_bills rb
  WHERE rb.id = NEW.recurring_bill_id;

  IF v_bill_flat_id IS NULL THEN
    RAISE EXCEPTION 'Parent recurring_bill not found' USING ERRCODE = '23503';
  END IF;

  IF v_bill_flat_id <> NEW.flat_id THEN
    RAISE EXCEPTION 'bill_instances.flat_id must match recurring_bills.flat_id' USING ERRCODE = '42501';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = NEW.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot create bill instances for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_bill_instance_parent() FROM PUBLIC;

CREATE TRIGGER trg_bill_instances_validate_parent
  BEFORE INSERT ON public.bill_instances
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_bill_instance_parent();

-- Protect immutable ownership/tenant/month columns
CREATE OR REPLACE FUNCTION public.prevent_bill_instances_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'bill_instances.flat_id is immutable';
  END IF;
  IF NEW.recurring_bill_id IS DISTINCT FROM OLD.recurring_bill_id THEN
    RAISE EXCEPTION 'bill_instances.recurring_bill_id is immutable';
  END IF;
  IF NEW.billing_month IS DISTINCT FROM OLD.billing_month THEN
    RAISE EXCEPTION 'bill_instances.billing_month is immutable';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'bill_instances.created_by is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_bill_instances_immutable_fields
  BEFORE UPDATE ON public.bill_instances
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_bill_instances_immutable_update();

-- Audit creation and state/amount changes into existing append-only public.audit_logs
CREATE OR REPLACE FUNCTION public.audit_bill_instances_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_actor_id uuid := COALESCE(auth.uid(), NEW.created_by);
  v_action text;
  v_before jsonb;
  v_after jsonb;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_action := 'BILL_INSTANCE_CREATED';
    v_before := NULL;
    v_after := jsonb_build_object(
      'recurring_bill_id', NEW.recurring_bill_id,
      'billing_month', NEW.billing_month,
      'expected_amount_paise', NEW.expected_amount_paise,
      'actual_amount_paise', NEW.actual_amount_paise,
      'due_date', NEW.due_date,
      'status', NEW.status
    );
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.expected_amount_paise IS NOT DISTINCT FROM OLD.expected_amount_paise
       AND NEW.actual_amount_paise IS NOT DISTINCT FROM OLD.actual_amount_paise
       AND NEW.due_date IS NOT DISTINCT FROM OLD.due_date
       AND NEW.status IS NOT DISTINCT FROM OLD.status
       AND NEW.paid_at IS NOT DISTINCT FROM OLD.paid_at THEN
      RETURN NEW;
    END IF;

    IF NEW.status = 'PAID' AND OLD.status <> 'PAID' THEN
      v_action := 'BILL_INSTANCE_PAID';
    ELSE
      v_action := 'BILL_INSTANCE_UPDATED';
    END IF;

    v_before := jsonb_build_object(
      'expected_amount_paise', OLD.expected_amount_paise,
      'actual_amount_paise', OLD.actual_amount_paise,
      'due_date', OLD.due_date,
      'status', OLD.status,
      'paid_at', OLD.paid_at
    );
    v_after := jsonb_build_object(
      'expected_amount_paise', NEW.expected_amount_paise,
      'actual_amount_paise', NEW.actual_amount_paise,
      'due_date', NEW.due_date,
      'status', NEW.status,
      'paid_at', NEW.paid_at
    );
  END IF;

  INSERT INTO public.audit_logs (
    flat_id,
    actor_user_id,
    action,
    entity_type,
    entity_id,
    before_data,
    after_data
  )
  VALUES (
    NEW.flat_id,
    v_actor_id,
    v_action,
    'bill_instance',
    NEW.id,
    v_before,
    v_after
  );

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.audit_bill_instances_changes() FROM PUBLIC;

CREATE TRIGGER trg_bill_instances_audit
  AFTER INSERT OR UPDATE ON public.bill_instances
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_bill_instances_changes();

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.bill_instances FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.bill_instances TO authenticated;

ALTER TABLE public.bill_instances ENABLE ROW LEVEL SECURITY;

CREATE POLICY bill_instances_select_member
  ON public.bill_instances
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

CREATE POLICY bill_instances_insert_admin
  ON public.bill_instances
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
  );

CREATE POLICY bill_instances_update_admin
  ON public.bill_instances
  FOR UPDATE
  TO authenticated
  USING (public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[]))
  WITH CHECK (public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[]));
