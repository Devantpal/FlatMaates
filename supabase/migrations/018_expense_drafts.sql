-- 018_expense_drafts.sql
-- Phase 3.4: Expense Drafts (intermediate pre-approval records; NOT official expenses/ledger).
-- Never stores raw SMS or Android notification text.

CREATE TYPE public.expense_category AS ENUM (
  'RENT',
  'ELECTRICITY',
  'WIFI',
  'WATER',
  'GAS',
  'GROCERIES',
  'FOOD',
  'TRANSPORT',
  'HOUSEHOLD',
  'OTHER'
);

CREATE TYPE public.expense_draft_source AS ENUM (
  'MANUAL',
  'PAYMENT_EVENT',
  'BILL_INSTANCE',
  'OTHER'
);

CREATE TYPE public.expense_draft_status AS ENUM (
  'DRAFT',
  'REVIEW_REQUIRED',
  'EDITED',
  'APPROVED',
  'REJECTED',
  'DUPLICATE'
);

CREATE TABLE public.expense_drafts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  payment_event_id uuid NULL REFERENCES public.payment_events(id) ON DELETE RESTRICT,
  bill_instance_id uuid NULL REFERENCES public.bill_instances(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  payer_member_id uuid NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  description text NOT NULL CHECK (
    char_length(trim(description)) >= 2
    AND char_length(description) <= 240
  ),
  category public.expense_category NOT NULL,
  draft_source public.expense_draft_source NOT NULL,
  status public.expense_draft_status NOT NULL DEFAULT 'DRAFT',
  occurred_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_expense_drafts_occurred_at
    CHECK (occurred_at <= created_at + interval '5 minutes'),
  CONSTRAINT chk_expense_drafts_source_links CHECK (
    (draft_source = 'PAYMENT_EVENT' AND payment_event_id IS NOT NULL)
    OR (draft_source = 'BILL_INSTANCE' AND bill_instance_id IS NOT NULL)
    OR (draft_source IN ('MANUAL', 'OTHER'))
  )
);

CREATE INDEX idx_expense_drafts_flat_occurred
  ON public.expense_drafts(flat_id, occurred_at DESC);

CREATE INDEX idx_expense_drafts_flat_status
  ON public.expense_drafts(flat_id, status);

-- Prevent accidental creation of multiple active drafts from the same Payment Event.
CREATE UNIQUE INDEX uq_expense_drafts_active_payment_event
  ON public.expense_drafts(payment_event_id)
  WHERE payment_event_id IS NOT NULL
    AND status NOT IN ('REJECTED', 'DUPLICATE');

CREATE TRIGGER trg_expense_drafts_updated_at
  BEFORE UPDATE ON public.expense_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Validate active flat and same-tenant payer_member_id, payment_event_id, bill_instance_id.
CREATE OR REPLACE FUNCTION public.validate_expense_draft_parents()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_flat_status public.flat_status;
  v_ref_flat_id uuid;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT f.status INTO v_flat_status
    FROM public.flats f
    WHERE f.id = NEW.flat_id;

    IF v_flat_status IS NULL THEN
      RAISE EXCEPTION 'Flat not found' USING ERRCODE = '23503';
    END IF;

    IF v_flat_status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Cannot create expense drafts for an archived flat' USING ERRCODE = 'P0001';
    END IF;
  END IF;

  IF NEW.payer_member_id IS NOT NULL THEN
    SELECT fm.flat_id INTO v_ref_flat_id
    FROM public.flat_members fm
    WHERE fm.id = NEW.payer_member_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Payer member not found' USING ERRCODE = '23503';
    END IF;

    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expense_drafts.payer_member_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF NEW.payment_event_id IS NOT NULL THEN
    SELECT pe.flat_id INTO v_ref_flat_id
    FROM public.payment_events pe
    WHERE pe.id = NEW.payment_event_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Referenced payment_event not found' USING ERRCODE = '23503';
    END IF;

    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expense_drafts.payment_event_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF NEW.bill_instance_id IS NOT NULL THEN
    SELECT bi.flat_id INTO v_ref_flat_id
    FROM public.bill_instances bi
    WHERE bi.id = NEW.bill_instance_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Referenced bill_instance not found' USING ERRCODE = '23503';
    END IF;

    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expense_drafts.bill_instance_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_expense_draft_parents() FROM PUBLIC;

CREATE TRIGGER trg_expense_drafts_validate_parents
  BEFORE INSERT OR UPDATE ON public.expense_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_expense_draft_parents();

-- Enforce immutable fields, lifecycle transitions, and member vs OWNER/ADMIN boundaries.
CREATE OR REPLACE FUNCTION public.enforce_expense_draft_update_rules()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_is_admin boolean := false;
BEGIN
  IF NEW.flat_id IS DISTINCT FROM OLD.flat_id THEN
    RAISE EXCEPTION 'expense_drafts.flat_id is immutable';
  END IF;
  IF NEW.created_by IS DISTINCT FROM OLD.created_by THEN
    RAISE EXCEPTION 'expense_drafts.created_by is immutable';
  END IF;
  IF NEW.draft_source IS DISTINCT FROM OLD.draft_source THEN
    RAISE EXCEPTION 'expense_drafts.draft_source is immutable';
  END IF;
  IF OLD.payment_event_id IS NOT NULL
     AND NEW.payment_event_id IS DISTINCT FROM OLD.payment_event_id THEN
    RAISE EXCEPTION 'expense_drafts.payment_event_id is immutable once set';
  END IF;
  IF OLD.bill_instance_id IS NOT NULL
     AND NEW.bill_instance_id IS DISTINCT FROM OLD.bill_instance_id THEN
    RAISE EXCEPTION 'expense_drafts.bill_instance_id is immutable once set';
  END IF;

  -- Terminal states cannot transition back to active states
  IF OLD.status IN ('REJECTED', 'DUPLICATE') AND NEW.status IS DISTINCT FROM OLD.status THEN
    RAISE EXCEPTION 'Terminal expense_draft status (%) cannot transition to %', OLD.status, NEW.status
      USING ERRCODE = 'P0001';
  END IF;

  IF OLD.status = 'APPROVED' AND NEW.status IN ('DRAFT', 'REVIEW_REQUIRED') THEN
    RAISE EXCEPTION 'APPROVED expense_draft cannot revert to %', NEW.status USING ERRCODE = 'P0001';
  END IF;

  IF v_uid IS NOT NULL THEN
    v_is_admin := public.has_flat_role(OLD.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]);
    IF NOT v_is_admin THEN
      IF OLD.status IN ('APPROVED', 'REJECTED', 'DUPLICATE') THEN
        RAISE EXCEPTION 'Ordinary members cannot modify finalized expense drafts' USING ERRCODE = '42501';
      END IF;

      IF NEW.status IN ('APPROVED', 'REJECTED', 'DUPLICATE') THEN
        RAISE EXCEPTION 'Only flat OWNER or ADMIN can approve, reject, or mark duplicate'
          USING ERRCODE = '42501';
      END IF;

      IF NEW.payment_event_id IS DISTINCT FROM OLD.payment_event_id
         OR NEW.bill_instance_id IS DISTINCT FROM OLD.bill_instance_id THEN
        RAISE EXCEPTION 'Only flat OWNER or ADMIN can link payment events or bill instances'
          USING ERRCODE = '42501';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_expense_drafts_immutable_and_lifecycle
  BEFORE UPDATE ON public.expense_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_expense_draft_update_rules();

-- Audit logging into append-only public.audit_logs
CREATE OR REPLACE FUNCTION public.audit_expense_drafts_changes()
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
    v_action := 'EXPENSE_DRAFT_CREATED';
    v_before := NULL;
    v_after := jsonb_build_object(
      'amount_paise', NEW.amount_paise,
      'description', NEW.description,
      'category', NEW.category,
      'draft_source', NEW.draft_source,
      'status', NEW.status,
      'payment_event_id', NEW.payment_event_id,
      'bill_instance_id', NEW.bill_instance_id
    );
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.amount_paise IS NOT DISTINCT FROM OLD.amount_paise
       AND NEW.description IS NOT DISTINCT FROM OLD.description
       AND NEW.category IS NOT DISTINCT FROM OLD.category
       AND NEW.payer_member_id IS NOT DISTINCT FROM OLD.payer_member_id
       AND NEW.payment_event_id IS NOT DISTINCT FROM OLD.payment_event_id
       AND NEW.bill_instance_id IS NOT DISTINCT FROM OLD.bill_instance_id
       AND NEW.occurred_at IS NOT DISTINCT FROM OLD.occurred_at
       AND NEW.status IS NOT DISTINCT FROM OLD.status THEN
      RETURN NEW;
    END IF;

    IF NEW.status = 'APPROVED' AND OLD.status <> 'APPROVED' THEN
      v_action := 'EXPENSE_DRAFT_APPROVED';
    ELSIF NEW.status = 'REJECTED' AND OLD.status <> 'REJECTED' THEN
      v_action := 'EXPENSE_DRAFT_REJECTED';
    ELSIF NEW.status = 'DUPLICATE' AND OLD.status <> 'DUPLICATE' THEN
      v_action := 'EXPENSE_DRAFT_DUPLICATE';
    ELSE
      v_action := 'EXPENSE_DRAFT_UPDATED';
    END IF;

    v_before := jsonb_build_object(
      'amount_paise', OLD.amount_paise,
      'description', OLD.description,
      'category', OLD.category,
      'status', OLD.status
    );
    v_after := jsonb_build_object(
      'amount_paise', NEW.amount_paise,
      'description', NEW.description,
      'category', NEW.category,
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
    'expense_draft',
    NEW.id,
    v_before,
    v_after
  );

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.audit_expense_drafts_changes() FROM PUBLIC;

CREATE TRIGGER trg_expense_drafts_audit
  AFTER INSERT OR UPDATE ON public.expense_drafts
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_expense_drafts_changes();

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.expense_drafts FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.expense_drafts TO authenticated;

ALTER TABLE public.expense_drafts ENABLE ROW LEVEL SECURITY;

CREATE POLICY expense_drafts_select_member
  ON public.expense_drafts
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

CREATE POLICY expense_drafts_insert_member
  ON public.expense_drafts
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.is_flat_member(flat_id, auth.uid())
    AND status IN ('DRAFT', 'REVIEW_REQUIRED')
  );

CREATE POLICY expense_drafts_update_authorized
  ON public.expense_drafts
  FOR UPDATE
  TO authenticated
  USING (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
    OR (
      created_by = auth.uid()
      AND public.is_flat_member(flat_id, auth.uid())
      AND status IN ('DRAFT', 'REVIEW_REQUIRED', 'EDITED')
    )
  )
  WITH CHECK (
    public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
    OR (
      created_by = auth.uid()
      AND public.is_flat_member(flat_id, auth.uid())
      AND status IN ('DRAFT', 'REVIEW_REQUIRED', 'EDITED')
    )
  );
