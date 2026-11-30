-- 020_expense_splits.sql
-- Phase 3.6: Atomic, immutable Expense Splits with strict sum & tenant invariants.

CREATE TABLE public.expense_splits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  expense_id uuid NOT NULL REFERENCES public.expenses(id) ON DELETE RESTRICT,
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_expense_splits_expense_member UNIQUE (expense_id, member_id)
);

CREATE INDEX idx_expense_splits_flat_expense
  ON public.expense_splits(flat_id, expense_id);

CREATE INDEX idx_expense_splits_member
  ON public.expense_splits(member_id);

-- Defense-in-depth immutability trigger: split rows cannot be updated or deleted.
CREATE OR REPLACE FUNCTION public.prevent_expense_split_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  RAISE EXCEPTION 'Expense splits are immutable financial history; UPDATE and DELETE are forbidden'
    USING ERRCODE = '42501';
END;
$$;

CREATE TRIGGER trg_expense_splits_immutable
  BEFORE UPDATE OR DELETE ON public.expense_splits
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_expense_split_mutation();

-- Atomic split creation RPC: validates auth, role, flat, members, duplicates, and exact sum.
CREATE OR REPLACE FUNCTION public.create_expense_splits(
  p_expense_id uuid,
  p_splits jsonb
)
RETURNS SETOF public.expense_splits
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_expense public.expenses;
  v_flat_status public.flat_status;
  v_existing_count integer;
  v_elem jsonb;
  v_member_id uuid;
  v_member_flat_id uuid;
  v_amount_paise bigint;
  v_total_paise bigint := 0;
  v_seen_members uuid[] := ARRAY[]::uuid[];
  v_split_count integer := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_splits IS NULL OR jsonb_typeof(p_splits) <> 'array' OR jsonb_array_length(p_splits) = 0 THEN
    RAISE EXCEPTION 'p_splits must be a non-empty JSON array' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_expense
  FROM public.expenses
  WHERE id = p_expense_id
  FOR UPDATE;

  IF v_expense.id IS NULL THEN
    RAISE EXCEPTION 'Official expense not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = v_expense.flat_id;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot create splits for an archived flat' USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_flat_role(v_expense.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only flat OWNER or ADMIN can create expense splits'
      USING ERRCODE = '42501';
  END IF;

  SELECT count(*) INTO v_existing_count
  FROM public.expense_splits
  WHERE expense_id = p_expense_id;

  IF v_existing_count > 0 THEN
    RAISE EXCEPTION 'Expense splits already exist for this expense' USING ERRCODE = '23505';
  END IF;

  FOR v_elem IN SELECT * FROM jsonb_array_elements(p_splits)
  LOOP
    v_member_id := (v_elem ->> 'member_id')::uuid;
    v_amount_paise := (v_elem ->> 'amount_paise')::bigint;

    IF v_member_id IS NULL THEN
      RAISE EXCEPTION 'Each split must specify member_id' USING ERRCODE = '22023';
    END IF;

    IF v_amount_paise IS NULL OR v_amount_paise <= 0 THEN
      RAISE EXCEPTION 'Each split amount_paise must be > 0' USING ERRCODE = '22023';
    END IF;

    IF v_member_id = ANY(v_seen_members) THEN
      RAISE EXCEPTION 'Duplicate member_id % in splits payload', v_member_id
        USING ERRCODE = '23505';
    END IF;
    v_seen_members := array_append(v_seen_members, v_member_id);

    SELECT fm.flat_id INTO v_member_flat_id
    FROM public.flat_members fm
    WHERE fm.id = v_member_id;

    IF v_member_flat_id IS NULL THEN
      RAISE EXCEPTION 'Member % not found', v_member_id USING ERRCODE = '23503';
    END IF;

    IF v_member_flat_id <> v_expense.flat_id THEN
      RAISE EXCEPTION 'Member % does not belong to the expense flat', v_member_id
        USING ERRCODE = '42501';
    END IF;

    v_total_paise := v_total_paise + v_amount_paise;
    v_split_count := v_split_count + 1;
  END LOOP;

  IF v_total_paise <> v_expense.amount_paise THEN
    RAISE EXCEPTION 'Split total (%) must equal official expense amount (%)',
      v_total_paise, v_expense.amount_paise
      USING ERRCODE = 'P0001';
  END IF;

  FOR v_elem IN SELECT * FROM jsonb_array_elements(p_splits)
  LOOP
    INSERT INTO public.expense_splits (
      expense_id,
      flat_id,
      member_id,
      amount_paise,
      created_by
    )
    VALUES (
      v_expense.id,
      v_expense.flat_id,
      (v_elem ->> 'member_id')::uuid,
      (v_elem ->> 'amount_paise')::bigint,
      v_uid
    );
  END LOOP;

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
    v_expense.flat_id,
    v_uid,
    'EXPENSE_SPLITS_CREATED',
    'expense',
    v_expense.id,
    NULL,
    jsonb_build_object(
      'expense_id', v_expense.id,
      'total_paise', v_total_paise,
      'split_count', v_split_count
    )
  );

  RETURN QUERY
    SELECT * FROM public.expense_splits
    WHERE expense_id = v_expense.id
    ORDER BY created_at, id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_expense_splits(uuid, jsonb) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_expense_splits(uuid, jsonb) TO authenticated;

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.expense_splits FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.expense_splits TO authenticated;

ALTER TABLE public.expense_splits ENABLE ROW LEVEL SECURITY;

CREATE POLICY expense_splits_select_member
  ON public.expense_splits
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));
