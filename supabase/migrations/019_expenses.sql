-- 019_expenses.sql
-- Phase 3.5: Authoritative Official Expenses (immutable financial records).

CREATE TABLE public.expenses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  expense_draft_id uuid NULL REFERENCES public.expense_drafts(id) ON DELETE RESTRICT,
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
  occurred_at timestamptz NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_expenses_occurred_at
    CHECK (occurred_at <= created_at + interval '5 minutes')
);

CREATE INDEX idx_expenses_flat_occurred
  ON public.expenses(flat_id, occurred_at DESC);

CREATE INDEX idx_expenses_flat_category
  ON public.expenses(flat_id, category);

-- Prevent multiple official expenses from being created from the same approved Expense Draft.
CREATE UNIQUE INDEX uq_expenses_expense_draft_id
  ON public.expenses(expense_draft_id)
  WHERE expense_draft_id IS NOT NULL;

-- Validate active flat, same-flat parents, and APPROVED draft requirement on INSERT.
CREATE OR REPLACE FUNCTION public.validate_expense_parents()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_flat_status public.flat_status;
  v_ref_flat_id uuid;
  v_draft_status public.expense_draft_status;
  v_pe_status public.payment_event_status;
BEGIN
  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = NEW.flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = '23503';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot record official expenses for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF NEW.payer_member_id IS NOT NULL THEN
    SELECT fm.flat_id INTO v_ref_flat_id
    FROM public.flat_members fm
    WHERE fm.id = NEW.payer_member_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Payer member not found' USING ERRCODE = '23503';
    END IF;
    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expenses.payer_member_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF NEW.expense_draft_id IS NOT NULL THEN
    SELECT ed.flat_id, ed.status INTO v_ref_flat_id, v_draft_status
    FROM public.expense_drafts ed
    WHERE ed.id = NEW.expense_draft_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Referenced expense_draft not found' USING ERRCODE = '23503';
    END IF;
    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expenses.expense_draft_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
    IF v_draft_status <> 'APPROVED' THEN
      RAISE EXCEPTION 'Only an APPROVED expense_draft can become an official expense (got %)', v_draft_status
        USING ERRCODE = 'P0001';
    END IF;
  END IF;

  IF NEW.payment_event_id IS NOT NULL THEN
    SELECT pe.flat_id, pe.status INTO v_ref_flat_id, v_pe_status
    FROM public.payment_events pe
    WHERE pe.id = NEW.payment_event_id;

    IF v_ref_flat_id IS NULL THEN
      RAISE EXCEPTION 'Referenced payment_event not found' USING ERRCODE = '23503';
    END IF;
    IF v_ref_flat_id <> NEW.flat_id THEN
      RAISE EXCEPTION 'expenses.payment_event_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
    IF v_pe_status IN ('REJECTED', 'DUPLICATE') THEN
      RAISE EXCEPTION 'Cannot link a % payment_event to an official expense', v_pe_status
        USING ERRCODE = 'P0001';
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
      RAISE EXCEPTION 'expenses.bill_instance_id must belong to the same flat' USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_expense_parents() FROM PUBLIC;

CREATE TRIGGER trg_expenses_validate_parents
  BEFORE INSERT ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.validate_expense_parents();

-- Defense-in-depth immutability trigger on public.expenses.
CREATE OR REPLACE FUNCTION public.prevent_expense_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  RAISE EXCEPTION 'Official expenses are immutable financial records; use a controlled correction workflow'
    USING ERRCODE = '42501';
END;
$$;

CREATE TRIGGER trg_expenses_immutable
  BEFORE UPDATE ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_expense_mutation();

-- Audit official expense creation into append-only public.audit_logs.
CREATE OR REPLACE FUNCTION public.audit_expense_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_actor_id uuid := COALESCE(auth.uid(), NEW.created_by);
BEGIN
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
    'EXPENSE_CREATED',
    'expense',
    NEW.id,
    NULL,
    jsonb_build_object(
      'amount_paise', NEW.amount_paise,
      'category', NEW.category,
      'expense_draft_id', NEW.expense_draft_id,
      'payment_event_id', NEW.payment_event_id,
      'bill_instance_id', NEW.bill_instance_id,
      'occurred_at', NEW.occurred_at
    )
  );

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.audit_expense_insert() FROM PUBLIC;

CREATE TRIGGER trg_expenses_audit
  AFTER INSERT ON public.expenses
  FOR EACH ROW
  EXECUTE FUNCTION public.audit_expense_insert();

-- Controlled RPC to convert an APPROVED Expense Draft into an Official Expense.
CREATE OR REPLACE FUNCTION public.create_official_expense_from_approved_draft(
  p_draft_id uuid,
  p_payer_member_id uuid DEFAULT NULL
)
RETURNS public.expenses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_draft public.expense_drafts;
  v_expense public.expenses;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_draft
  FROM public.expense_drafts
  WHERE id = p_draft_id
  FOR UPDATE;

  IF v_draft.id IS NULL THEN
    RAISE EXCEPTION 'Expense draft not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.has_flat_role(v_draft.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can create official expenses from drafts'
      USING ERRCODE = '42501';
  END IF;

  IF v_draft.status <> 'APPROVED' THEN
    RAISE EXCEPTION 'Expense draft must be APPROVED before creating an official expense (current: %)', v_draft.status
      USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.expenses (
    flat_id,
    expense_draft_id,
    payment_event_id,
    bill_instance_id,
    created_by,
    payer_member_id,
    amount_paise,
    description,
    category,
    occurred_at
  )
  VALUES (
    v_draft.flat_id,
    v_draft.id,
    v_draft.payment_event_id,
    v_draft.bill_instance_id,
    v_uid,
    COALESCE(p_payer_member_id, v_draft.payer_member_id),
    v_draft.amount_paise,
    v_draft.description,
    v_draft.category,
    v_draft.occurred_at
  )
  RETURNING * INTO v_expense;

  RETURN v_expense;
END;
$$;

REVOKE ALL ON FUNCTION public.create_official_expense_from_approved_draft(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_official_expense_from_approved_draft(uuid, uuid) TO authenticated;

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.expenses FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT ON public.expenses TO authenticated;

ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;

CREATE POLICY expenses_select_member
  ON public.expenses
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));

CREATE POLICY expenses_insert_admin
  ON public.expenses
  FOR INSERT
  TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    AND public.has_flat_role(flat_id, auth.uid(), ARRAY['OWNER', 'ADMIN']::public.flat_role[])
  );
