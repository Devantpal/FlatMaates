-- 015_recurring_bills.sql
-- Phase 3.1: Recurring household bill configuration (separate from monthly bill_instances).

CREATE TYPE public.bill_category AS ENUM (
  'RENT',
  'ELECTRICITY',
  'WIFI',
  'WATER',
  'GAS',
  'OTHER'
);

CREATE TYPE public.bill_frequency AS ENUM (
  'MONTHLY'
);

CREATE TABLE public.recurring_bills (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  name text NOT NULL CHECK (char_length(trim(name)) >= 2 AND char_length(trim(name)) <= 100),
  category public.bill_category NOT NULL,
  expected_amount_paise bigint NOT NULL CHECK (expected_amount_paise > 0),
  frequency public.bill_frequency NOT NULL DEFAULT 'MONTHLY',
  due_day smallint NOT NULL CHECK (due_day BETWEEN 1 AND 31),
  active boolean NOT NULL DEFAULT true,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_recurring_bills_flat_active
  ON public.recurring_bills(flat_id, active);

CREATE INDEX idx_recurring_bills_flat_category
  ON public.recurring_bills(flat_id, category);

-- Maintain updated_at
CREATE TRIGGER trg_recurring_bills_updated_at
  BEFORE UPDATE ON public.recurring_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Protect immutable ownership/tenant columns
CREATE OR REPLACE FUNCTION public.prevent_recurring_bills_immutable_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'recurring_bills.flat_id is immutable';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'recurring_bills.created_by is immutable';
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_recurring_bills_immutable_fields
  BEFORE UPDATE ON public.recurring_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_recurring_bills_immutable_update();

-- Audit configuration changes into existing append-only public.audit_logs
CREATE OR REPLACE FUNCTION public.audit_recurring_bills_changes()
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
    v_action := 'BILL_CREATED';
    v_before := NULL;
    v_after := jsonb_build_object(
      'name', NEW.name,
      'category', NEW.category,
      'expected_amount_paise', NEW.expected_amount_paise,
      'frequency', NEW.frequency,
      'due_day', NEW.due_day,
      'active', NEW.active
    );
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.name IS NOT DISTINCT FROM OLD.name
       AND NEW.category IS NOT DISTINCT FROM OLD.category
       AND NEW.expected_amount_paise IS NOT DISTINCT FROM OLD.expected_amount_paise
       AND NEW.frequency IS NOT DISTINCT FROM OLD.frequency
       AND NEW.due_day IS NOT DISTINCT FROM OLD.due_day
       AND NEW.active IS NOT DISTINCT FROM OLD.active THEN
      RETURN NEW;
    END IF;

    IF NEW.active IS DISTINCT FROM OLD.active
       AND NEW.name IS NOT DISTINCT FROM OLD.name
       AND NEW.category IS NOT DISTINCT FROM OLD.category
       AND NEW.expected_amount_paise IS NOT DISTINCT FROM OLD.expected_amount_paise
       AND NEW.frequency IS NOT DISTINCT FROM OLD.frequency
       AND NEW.due_day IS NOT DISTINCT FROM OLD.due_day THEN
      v_action := CASE WHEN NEW.active THEN 'BILL_ACTIVATED' ELSE 'BILL_DEACTIVATED' END;
    ELSE
      v_action := 'BILL_UPDATED';
    END IF;

    v_before := jsonb_build_object(
      'name', OLD.name,
      'category', OLD.category,
      'expected_amount_paise', OLD.expected_amount_paise,
      'frequency', OLD.frequency,
      'due_day', OLD.due_day,
      'active', OLD.active
    );
    v_after := jsonb_build_object(
      'name', NEW.name,
      'category', NEW.category,
      'expected_amount_paise', NEW.expected_amount_paise,
      'frequency', NEW.frequency,
      'due_day', NEW.due_day,
      'active', NEW.active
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
    'recurring_bill',
    NEW.id,
    v_before,
    v_after
  );

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.audit_recurring_bills_changes() FROM PUBLIC;

CREATE TRIGGER trg_recurring_bills_audit
  AFTER INSERT OR UPDATE ON public.recurring_bills
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_recurring_bills_changes();

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.recurring_bills FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.recurring_bills TO authenticated;

ALTER TABLE public.recurring_bills ENABLE ROW LEVEL SECURITY;

-- Active members of the flat can view recurring bills.
CREATE POLICY recurring_bills_select_member
  ON public.recurring_bills
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

-- Only OWNER or ADMIN of an ACTIVE flat can create recurring bills (as themselves).
CREATE POLICY recurring_bills_insert_admin
  ON public.recurring_bills
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
    AND EXISTS (
      SELECT 1
      FROM public.flats f
      WHERE f.id = flat_id
        AND f.status = 'ACTIVE'
    )
  );

-- Only OWNER or ADMIN can update or activate/deactivate recurring bills.
CREATE POLICY recurring_bills_update_admin
  ON public.recurring_bills
  FOR UPDATE
  TO authenticated
  USING (public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[]))
  WITH CHECK (public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[]));
