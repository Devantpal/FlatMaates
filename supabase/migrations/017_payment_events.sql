-- 017_payment_events.sql
-- Phase 3.3: Normalized payment events (intermediate state between Bill Instances and Expense Drafts).
-- Never stores raw SMS or Android notification text.

CREATE TYPE public.payment_method AS ENUM (
  'UPI',
  'BANK_TRANSFER',
  'CASH',
  'CARD',
  'OTHER'
);

CREATE TYPE public.payment_source AS ENUM (
  'MANUAL',
  'ANDROID_NOTIFICATION',
  'SMS',
  'IMPORT',
  'OTHER'
);

CREATE TYPE public.payment_event_status AS ENUM (
  'DETECTED',
  'REVIEW_REQUIRED',
  'LINKED',
  'REJECTED',
  'DUPLICATE'
);

CREATE TABLE public.payment_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  bill_instance_id uuid NULL REFERENCES public.bill_instances(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  occurred_at timestamptz NOT NULL,
  detected_at timestamptz NOT NULL DEFAULT now(),
  payment_method public.payment_method NOT NULL,
  source public.payment_source NOT NULL,
  reference text NULL CHECK (
    reference IS NULL
    OR (char_length(trim(reference)) >= 1 AND char_length(reference) <= 128)
  ),
  reference_hash text NULL CHECK (
    reference_hash IS NULL
    OR (char_length(reference_hash) >= 16 AND char_length(reference_hash) <= 128)
  ),
  status public.payment_event_status NOT NULL DEFAULT 'DETECTED',
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_payment_events_timestamps
    CHECK (occurred_at <= detected_at + interval '5 minutes'),
  CONSTRAINT chk_payment_events_linked_requires_bill
    CHECK (status <> 'LINKED' OR bill_instance_id IS NOT NULL)
);

CREATE INDEX idx_payment_events_flat_occurred
  ON public.payment_events(flat_id, occurred_at DESC);

CREATE INDEX idx_payment_events_flat_status
  ON public.payment_events(flat_id, status);

CREATE INDEX idx_payment_events_bill_instance
  ON public.payment_events(bill_instance_id)
  WHERE bill_instance_id IS NOT NULL;

-- Deterministic deduplication by (flat_id, reference_hash) for active/non-rejected events.
CREATE UNIQUE INDEX uq_payment_events_flat_ref_hash
  ON public.payment_events(flat_id, reference_hash)
  WHERE reference_hash IS NOT NULL
    AND status NOT IN ('REJECTED', 'DUPLICATE');

CREATE TRIGGER trg_payment_events_updated_at
  BEFORE UPDATE ON public.payment_events
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Validate flat is ACTIVE on INSERT and bill_instance_id belongs to the same flat.
CREATE OR REPLACE FUNCTION public.validate_payment_event_parent()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_flat_status public.flat_status;
  v_bill_flat_id uuid;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT f.status INTO v_flat_status
    FROM public.flats f
    WHERE f.id = NEW.flat_id;

    IF v_flat_status IS NULL THEN
      RAISE EXCEPTION 'Flat not found' USING ERRCODE = '23503';
    END IF;

    IF v_flat_status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Cannot record payment events for an archived flat' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  IF NEW.bill_instance_id IS NOT NULL THEN
    SELECT bi.flat_id INTO v_bill_flat_id
    FROM public.bill_instances bi
    WHERE bi.id = NEW.bill_instance_id;

    IF v_bill_flat_id IS NULL THEN
      RAISE EXCEPTION 'Referenced bill_instance not found' USING ERRCODE = '23503';
    END IF;

    IF v_bill_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'payment_events.flat_id must match bill_instances.flat_id' USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_payment_event_parent() FROM PUBLIC;

CREATE TRIGGER trg_payment_events_validate_parent
  BEFORE INSERT OR UPDATE ON public.payment_events
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_payment_event_parent();

-- Enforce immutable fields, lifecycle transitions, and member vs admin update boundaries.
CREATE OR REPLACE FUNCTION public.enforce_payment_event_update_rules()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_is_admin boolean := false;
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'payment_events.flat_id is immutable';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'payment_events.created_by is immutable';
  END IF;
  IF NEW.occurred_at IS DISTINCT FROM OLD.occurred_at THEN
    RAISE EXCEPTION 'payment_events.occurred_at is immutable';
  END IF;
  IF NEW.detected_at IS DISTINCT FROM OLD.detected_at THEN
    RAISE EXCEPTION 'payment_events.detected_at is immutable';
  END IF;
  IF NEW.source IS DISTINCT FROM OLD.source THEN
    RAISE EXCEPTION 'payment_events.source is immutable';
  END IF;
  IF OLD.bill_instance_id IS NOT NULL
     AND NEW.bill_instance_id IS DISTINCT FROM OLD.bill_instance_id THEN
    RAISE EXCEPTION 'payment_events.bill_instance_id is immutable once linked';
  END IF;

  -- Terminal states cannot transition back to active states
  IF OLD.status IN ('REJECTED', 'DUPLICATE') AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Terminal payment_event status (%) cannot transition to %', OLD.status, NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  IF OLD.status = 'LINKED' AND NEW.status = 'DETECTED' THEN
    RAISE EXCEPTION 'LINKED payment_event cannot revert to DETECTED' USING ERRCODE = 'P0001';
  END IF;

  IF v_uid IS NOT NULL THEN
    v_is_admin := public.has_flat_role(OLD.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]);
    IF NOT v_is_admin THEN
      IF NEW.status IS DISTINCT FROM OLD.status
         OR NEW.bill_instance_id IS DISTINCT FROM OLD.bill_instance_id THEN
        RAISE EXCEPTION 'Only flat OWNER or ADMIN can change payment_event review status or link a bill'
          USING ERRCODE = '42501';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_payment_events_immutable_and_lifecycle
  BEFORE UPDATE ON public.payment_events
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_payment_event_update_rules();

-- Audit logging into append-only public.audit_logs
CREATE OR REPLACE FUNCTION public.audit_payment_events_changes()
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
    v_action := 'PAYMENT_EVENT_CREATED';
    v_before := NULL;
    v_after := jsonb_build_object(
      'amount_paise', NEW.amount_paise,
      'payment_method', NEW.payment_method,
      'source', NEW.source,
      'status', NEW.status,
      'bill_instance_id', NEW.bill_instance_id
    );
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.amount_paise IS NOT DISTINCT FROM OLD.amount_paise
       AND NEW.payment_method IS NOT DISTINCT FROM OLD.payment_method
       AND NEW.bill_instance_id IS NOT DISTINCT FROM OLD.bill_instance_id
       AND NEW.reference IS NOT DISTINCT FROM OLD.reference
       AND NEW.reference_hash IS NOT DISTINCT FROM OLD.reference_hash
       AND NEW.status IS NOT DISTINCT FROM OLD.status THEN
      RETURN NEW;
    END IF;

    IF NEW.status = 'LINKED' AND OLD.status <> 'LINKED' THEN
      v_action := 'PAYMENT_EVENT_LINKED';
    ELSIF NEW.status = 'REJECTED' AND OLD.status <> 'REJECTED' THEN
      v_action := 'PAYMENT_EVENT_REJECTED';
    ELSIF NEW.status = 'DUPLICATE' AND OLD.status <> 'DUPLICATE' THEN
      v_action := 'PAYMENT_EVENT_DUPLICATE';
    ELSE
      v_action := 'PAYMENT_EVENT_UPDATED';
    END IF;

    v_before := jsonb_build_object(
      'amount_paise', OLD.amount_paise,
      'payment_method', OLD.payment_method,
      'bill_instance_id', OLD.bill_instance_id,
      'status', OLD.status
    );
    v_after := jsonb_build_object(
      'amount_paise', NEW.amount_paise,
      'payment_method', NEW.payment_method,
      'bill_instance_id', NEW.bill_instance_id,
      'status', NEW.status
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
    'payment_event',
    NEW.id,
    v_before,
    v_after
  );

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.audit_payment_events_changes() FROM PUBLIC;

CREATE TRIGGER trg_payment_events_audit
  AFTER INSERT OR UPDATE ON public.payment_events
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_payment_events_changes();

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.payment_events FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.payment_events TO authenticated;

ALTER TABLE public.payment_events ENABLE ROW LEVEL SECURITY;

CREATE POLICY payment_events_select_member
  ON public.payment_events
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

CREATE POLICY payment_events_insert_member
  ON public.payment_events
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.is_flat_member(flat_id, auth.uid())
    AND status IN ('DETECTED', 'REVIEW_REQUIRED')
  );

CREATE POLICY payment_events_update_authorized
  ON public.payment_events
  FOR UPDATE
  TO authenticated
  USING (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
    OR (
      created_by = auth.uid()
      AND public.is_flat_member(flat_id, auth.uid())
      AND status IN ('DETECTED', 'REVIEW_REQUIRED')
    )
  )
  WITH CHECK (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
    OR (
      created_by = auth.uid()
      AND public.is_flat_member(flat_id, auth.uid())
      AND status IN ('DETECTED', 'REVIEW_REQUIRED')
    )
  );
