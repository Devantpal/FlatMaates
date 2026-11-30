-- 021_ledger_entries.sql
-- Phase 3.7: Immutable two-sided Ledger Entries (CREDIT for payer, DEBIT per split).

CREATE TYPE public.ledger_entry_type AS ENUM (
  'CREDIT',
  'DEBIT'
);

CREATE TABLE public.ledger_entries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  flat_id uuid NOT NULL REFERENCES public.flats(id) ON DELETE RESTRICT,
  expense_id uuid NOT NULL REFERENCES public.expenses(id) ON DELETE RESTRICT,
  member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT,
  entry_type public.ledger_entry_type NOT NULL,
  amount_paise bigint NOT NULL CHECK (amount_paise > 0),
  source_split_id uuid NULL REFERENCES public.expense_splits(id) ON DELETE RESTRICT,
  created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_ledger_entries_source_split CHECK (
    (entry_type = 'DEBIT' AND source_split_id IS NOT NULL)
    OR (entry_type = 'CREDIT' AND source_split_id IS NULL)
  )
);

CREATE INDEX idx_ledger_entries_flat_expense
  ON public.ledger_entries(flat_id, expense_id);

CREATE INDEX idx_ledger_entries_flat_member
  ON public.ledger_entries(flat_id, member_id);

-- Idempotency: one CREDIT per (expense, member) and one DEBIT per (expense, split).
CREATE UNIQUE INDEX uq_ledger_entries_credit
  ON public.ledger_entries(expense_id, entry_type, member_id)
  WHERE entry_type = 'CREDIT';

CREATE UNIQUE INDEX uq_ledger_entries_debit
  ON public.ledger_entries(expense_id, entry_type, source_split_id)
  WHERE entry_type = 'DEBIT';

-- Immutability trigger: ledger entries are permanent financial history.
CREATE OR REPLACE FUNCTION public.prevent_ledger_entry_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  RAISE EXCEPTION 'Ledger entries are immutable financial history; UPDATE and DELETE are forbidden'
    USING ERRCODE = '42501';
END;
$$;

CREATE TRIGGER trg_ledger_entries_immutable
  BEFORE UPDATE OR DELETE ON public.ledger_entries
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_ledger_entry_mutation();

-- Atomic SECURITY DEFINER RPC: the ONLY supported way to create ledger entries.
CREATE OR REPLACE FUNCTION public.create_ledger_entries_from_expense(
  p_expense_id uuid
)
RETURNS SETOF public.ledger_entries
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_expense public.expenses;
  v_flat_status public.flat_status;
  v_payer public.flat_members;
  v_existing_count integer;
  v_split record;
  v_split_count integer := 0;
  v_split_sum bigint := 0;
  v_credit_sum bigint := 0;
  v_debit_sum bigint := 0;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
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
    RAISE EXCEPTION 'Cannot generate ledger entries for an inactive/archived flat'
      USING ERRCODE = 'P0001';
  END IF;

  IF NOT public.has_flat_role(v_expense.flat_id, v_uid, ARRAY['OWNER', 'ADMIN']::public.flat_role[]) THEN
    RAISE EXCEPTION 'Only active flat OWNER or ADMIN can generate ledger entries'
      USING ERRCODE = '42501';
  END IF;

  IF v_expense.payer_member_id IS NULL THEN
    RAISE EXCEPTION 'Official expense must have a payer_member_id before generating ledger entries'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT * INTO v_payer
  FROM public.flat_members fm
  WHERE fm.id = v_expense.payer_member_id;

  IF v_payer.id IS NULL OR v_payer.flat_id <> v_expense.flat_id OR v_payer.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Expense payer must be an ACTIVE member of the same flat'
      USING ERRCODE = 'P0001';
  END IF;

  SELECT count(*) INTO v_existing_count
  FROM public.ledger_entries
  WHERE expense_id = p_expense_id;

  IF v_existing_count > 0 THEN
    RAISE EXCEPTION 'Ledger entries already exist for this expense'
      USING ERRCODE = '23505';
  END IF;

  -- Lock and validate all associated expense splits
  FOR v_split IN
    SELECT es.id, es.flat_id, es.member_id, es.amount_paise, fm.flat_id AS member_flat_id, fm.status AS member_status
    FROM public.expense_splits es
    JOIN public.flat_members fm ON fm.id = es.member_id
    WHERE es.expense_id = p_expense_id
    FOR UPDATE OF es
  LOOP
    IF v_split.flat_id <> v_expense.flat_id OR v_split.member_flat_id <> v_expense.flat_id THEN
      RAISE EXCEPTION 'Split member/flat mismatch for expense %', p_expense_id
        USING ERRCODE = '42501';
    END IF;

    IF v_split.member_status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Inactive member % cannot participate in newly generated ledger', v_split.member_id
        USING ERRCODE = 'P0001';
    END IF;

    IF v_split.amount_paise <= 0 THEN
      RAISE EXCEPTION 'Split amount_paise must be > 0' USING ERRCODE = '22023';
    END IF;

    v_split_sum := v_split_sum + v_split.amount_paise;
    v_split_count := v_split_count + 1;
  END LOOP;

  IF v_split_count = 0 THEN
    RAISE EXCEPTION 'Expense must have at least one split before generating ledger entries'
      USING ERRCODE = 'P0001';
  END IF;

  IF v_split_sum <> v_expense.amount_paise THEN
    RAISE EXCEPTION 'Split total (%) must equal expense amount (%)',
      v_split_sum, v_expense.amount_paise
      USING ERRCODE = 'P0001';
  END IF;

  -- 1. Insert exactly one CREDIT entry for the payer
  INSERT INTO public.ledger_entries (
    flat_id,
    expense_id,
    member_id,
    entry_type,
    amount_paise,
    source_split_id,
    created_by
  )
  VALUES (
    v_expense.flat_id,
    v_expense.id,
    v_expense.payer_member_id,
    'CREDIT',
    v_expense.amount_paise,
    NULL,
    v_uid
  );

  -- 2. Insert one DEBIT entry per split
  INSERT INTO public.ledger_entries (
    flat_id,
    expense_id,
    member_id,
    entry_type,
    amount_paise,
    source_split_id,
    created_by
  )
  SELECT
    v_expense.flat_id,
    v_expense.id,
    es.member_id,
    'DEBIT'::public.ledger_entry_type,
    es.amount_paise,
    es.id,
    v_uid
  FROM public.expense_splits es
  WHERE es.expense_id = v_expense.id;

  -- Verify accounting invariant inside the transaction
  SELECT
    COALESCE(SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN entry_type = 'DEBIT' THEN amount_paise ELSE 0 END), 0)
  INTO v_credit_sum, v_debit_sum
  FROM public.ledger_entries
  WHERE expense_id = v_expense.id;

  IF v_credit_sum <> v_expense.amount_paise
     OR v_debit_sum <> v_expense.amount_paise
     OR (v_credit_sum - v_debit_sum) <> 0 THEN
    RAISE EXCEPTION 'Ledger zero-sum invariant failed (credit=%, debit=%)',
      v_credit_sum, v_debit_sum
      USING ERRCODE = 'P0001';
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
    v_expense.flat_id,
    v_uid,
    'LEDGER_ENTRIES_CREATED',
    'expense',
    v_expense.id,
    NULL,
    jsonb_build_object(
      'expense_id', v_expense.id,
      'total_paise', v_expense.amount_paise,
      'credit_paise', v_credit_sum,
      'debit_paise', v_debit_sum,
      'credit_count', 1,
      'debit_count', v_split_count,
      'entry_count', 1 + v_split_count
    )
  );

  RETURN QUERY
    SELECT * FROM public.ledger_entries
    WHERE expense_id = v_expense.id
    ORDER BY entry_type, created_at, id;
END;
$$;

REVOKE ALL ON FUNCTION public.create_ledger_entries_from_expense(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_ledger_entries_from_expense(uuid) TO authenticated;

-- ============================================================================
-- TABLE PRIVILEGES & RLS
-- ============================================================================
REVOKE ALL ON public.ledger_entries FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.ledger_entries TO authenticated;

ALTER TABLE public.ledger_entries ENABLE ROW LEVEL SECURITY;

CREATE POLICY ledger_entries_select_member
  ON public.ledger_entries
  FOR SELECT
  TO authenticated
  USING (public.is_flat_member(flat_id, auth.uid()));
