-- Phase 11.1 & 11.6: Atomic Equal-Split Expense & Utility Bill Payment RPCs
-- Preserves integer paise accounting, zero-sum ledger invariant, and audit logging.

CREATE OR REPLACE FUNCTION public._post_equal_split_expense(
  p_flat_id uuid,
  p_actor_uid uuid,
  p_payer_member_id uuid,
  p_amount_paise bigint,
  p_description text,
  p_category public.expense_category,
  p_split_member_ids uuid[],
  p_occurred_at timestamptz,
  p_draft_id uuid DEFAULT NULL,
  p_bill_instance_id uuid DEFAULT NULL
)
RETURNS public.expenses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_flat_status public.flat_status;
  v_payer_status public.membership_status;
  v_payer_flat_id uuid;
  v_clean_members uuid[];
  v_member_count integer;
  v_base_paise bigint;
  v_rem_paise bigint;
  v_idx integer := 0;
  v_mid uuid;
  v_share_paise bigint;
  v_expense public.expenses;
  v_credit_sum bigint := 0;
  v_debit_sum bigint := 0;
  v_m_flat uuid;
  v_m_status public.membership_status;
BEGIN
  IF p_amount_paise IS NULL OR p_amount_paise <= 0 THEN
    RAISE EXCEPTION 'Expense amount must be > 0 paise' USING ERRCODE = '22023';
  END IF;

  IF p_description IS NULL OR length(trim(p_description)) = 0 THEN
    RAISE EXCEPTION 'Expense description is required' USING ERRCODE = '22023';
  END IF;

  SELECT f.status INTO v_flat_status
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat_status IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_flat_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Cannot post expenses to an archived flat' USING ERRCODE = 'P0001';
  END IF;

  SELECT fm.flat_id, fm.status
  INTO v_payer_flat_id, v_payer_status
  FROM public.flat_members fm
  WHERE fm.id = p_payer_member_id;

  IF v_payer_flat_id IS NULL OR v_payer_flat_id <> p_flat_id OR v_payer_status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Payer must be an ACTIVE member of the flat' USING ERRCODE = 'P0001';
  END IF;

  -- Deduplicate and sort split member IDs deterministically
  SELECT ARRAY_AGG(DISTINCT x ORDER BY x)
  INTO v_clean_members
  FROM unnest(p_split_member_ids) AS x
  WHERE x IS NOT NULL;

  v_member_count := COALESCE(array_length(v_clean_members, 1), 0);
  IF v_member_count = 0 THEN
    RAISE EXCEPTION 'At least one active split member is required' USING ERRCODE = '22023';
  END IF;

  FOREACH v_mid IN ARRAY v_clean_members
  LOOP
    SELECT fm.flat_id, fm.status
    INTO v_m_flat, v_m_status
    FROM public.flat_members fm
    WHERE fm.id = v_mid;

    IF v_m_flat IS NULL OR v_m_flat <> p_flat_id OR v_m_status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Split member % must be an ACTIVE member of the flat', v_mid
        USING ERRCODE = '42501';
    END IF;
  END LOOP;

  INSERT INTO public.expenses (
    flat_id,
    expense_draft_id,
    bill_instance_id,
    created_by,
    payer_member_id,
    amount_paise,
    description,
    category,
    occurred_at
  )
  VALUES (
    p_flat_id,
    p_draft_id,
    p_bill_instance_id,
    p_actor_uid,
    p_payer_member_id,
    p_amount_paise,
    trim(p_description),
    p_category,
    COALESCE(p_occurred_at, now())
  )
  RETURNING * INTO v_expense;

  v_base_paise := p_amount_paise / v_member_count;
  v_rem_paise := p_amount_paise % v_member_count;

  FOREACH v_mid IN ARRAY v_clean_members
  LOOP
    v_idx := v_idx + 1;
    v_share_paise := v_base_paise + CASE WHEN v_idx <= v_rem_paise THEN 1 ELSE 0 END;

    IF v_share_paise > 0 THEN
      INSERT INTO public.expense_splits (
        expense_id,
        flat_id,
        member_id,
        amount_paise,
        created_by
      )
      VALUES (
        v_expense.id,
        p_flat_id,
        v_mid,
        v_share_paise,
        p_actor_uid
      );
    END IF;
  END LOOP;

  -- 1 CREDIT for payer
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
    p_flat_id,
    v_expense.id,
    p_payer_member_id,
    'CREDIT',
    p_amount_paise,
    NULL,
    p_actor_uid
  );

  -- 1 DEBIT per split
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
    p_flat_id,
    v_expense.id,
    es.member_id,
    'DEBIT'::public.ledger_entry_type,
    es.amount_paise,
    es.id,
    p_actor_uid
  FROM public.expense_splits es
  WHERE es.expense_id = v_expense.id;

  SELECT
    COALESCE(SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN entry_type = 'DEBIT' THEN amount_paise ELSE 0 END), 0)
  INTO v_credit_sum, v_debit_sum
  FROM public.ledger_entries
  WHERE expense_id = v_expense.id;

  IF v_credit_sum <> p_amount_paise
     OR v_debit_sum <> p_amount_paise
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
    p_flat_id,
    p_actor_uid,
    'EXPENSE_POSTED_EQUAL_SPLIT',
    'expense',
    v_expense.id,
    NULL,
    jsonb_build_object(
      'expense_id', v_expense.id,
      'amount_paise', p_amount_paise,
      'split_count', v_member_count,
      'draft_id', p_draft_id,
      'bill_instance_id', p_bill_instance_id
    )
  );

  RETURN v_expense;
END;
$$;

REVOKE ALL ON FUNCTION public._post_equal_split_expense(
  uuid, uuid, uuid, bigint, text, public.expense_category, uuid[], timestamptz, uuid, uuid
) FROM PUBLIC;

CREATE OR REPLACE FUNCTION public.create_manual_expense_equal_split(
  p_flat_id uuid,
  p_amount_paise bigint,
  p_description text,
  p_category public.expense_category,
  p_payer_member_id uuid,
  p_split_member_ids uuid[],
  p_occurred_at timestamptz DEFAULT now()
)
RETURNS public.expenses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_caller_member_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT fm.id INTO v_caller_member_id
  FROM public.flat_members fm
  WHERE fm.flat_id = p_flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE'
  LIMIT 1;

  IF v_caller_member_id IS NULL THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  RETURN public._post_equal_split_expense(
    p_flat_id => p_flat_id,
    p_actor_uid => v_uid,
    p_payer_member_id => COALESCE(p_payer_member_id, v_caller_member_id),
    p_amount_paise => p_amount_paise,
    p_description => p_description,
    p_category => COALESCE(p_category, 'OTHER'::public.expense_category),
    p_split_member_ids => p_split_member_ids,
    p_occurred_at => p_occurred_at,
    p_draft_id => NULL,
    p_bill_instance_id => NULL
  );
END;
$$;

REVOKE ALL ON FUNCTION public.create_manual_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.create_manual_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) FROM anon;
GRANT EXECUTE ON FUNCTION public.create_manual_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) TO authenticated;

CREATE OR REPLACE FUNCTION public.approve_detected_expense_equal_split(
  p_flat_id uuid,
  p_amount_paise bigint,
  p_description text,
  p_category public.expense_category,
  p_payer_member_id uuid,
  p_split_member_ids uuid[],
  p_occurred_at timestamptz DEFAULT now()
)
RETURNS public.expenses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_caller_member_id uuid;
  v_payer uuid;
  v_draft_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT fm.id INTO v_caller_member_id
  FROM public.flat_members fm
  WHERE fm.flat_id = p_flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE'
  LIMIT 1;

  IF v_caller_member_id IS NULL THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  v_payer := COALESCE(p_payer_member_id, v_caller_member_id);

  INSERT INTO public.expense_drafts (
    flat_id,
    created_by,
    payer_member_id,
    amount_paise,
    description,
    category,
    draft_source,
    status,
    occurred_at
  )
  VALUES (
    p_flat_id,
    v_uid,
    v_payer,
    p_amount_paise,
    trim(p_description),
    COALESCE(p_category, 'OTHER'::public.expense_category),
    'PAYMENT_EVENT'::public.expense_draft_source,
    'APPROVED'::public.expense_draft_status,
    COALESCE(p_occurred_at, now())
  )
  RETURNING id INTO v_draft_id;

  RETURN public._post_equal_split_expense(
    p_flat_id => p_flat_id,
    p_actor_uid => v_uid,
    p_payer_member_id => v_payer,
    p_amount_paise => p_amount_paise,
    p_description => p_description,
    p_category => COALESCE(p_category, 'OTHER'::public.expense_category),
    p_split_member_ids => p_split_member_ids,
    p_occurred_at => p_occurred_at,
    p_draft_id => v_draft_id,
    p_bill_instance_id => NULL
  );
END;
$$;

REVOKE ALL ON FUNCTION public.approve_detected_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.approve_detected_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) FROM anon;
GRANT EXECUTE ON FUNCTION public.approve_detected_expense_equal_split(
  uuid, bigint, text, public.expense_category, uuid, uuid[], timestamptz
) TO authenticated;

CREATE OR REPLACE FUNCTION public.mark_bill_instance_paid_with_expense(
  p_instance_id uuid,
  p_actual_amount_paise bigint,
  p_payer_member_id uuid DEFAULT NULL,
  p_paid_at timestamptz DEFAULT now()
)
RETURNS public.expenses
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid := auth.uid();
  v_instance public.bill_instances;
  v_bill public.recurring_bills;
  v_caller_member_id uuid;
  v_active_members uuid[];
  v_exp_category public.expense_category;
  v_existing_expense_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_instance
  FROM public.bill_instances
  WHERE id = p_instance_id
  FOR UPDATE;

  IF v_instance.id IS NULL THEN
    RAISE EXCEPTION 'Bill instance not found' USING ERRCODE = 'P0002';
  END IF;

  SELECT fm.id INTO v_caller_member_id
  FROM public.flat_members fm
  WHERE fm.flat_id = v_instance.flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE'
  LIMIT 1;

  IF v_caller_member_id IS NULL THEN
    RAISE EXCEPTION 'Active flat membership required' USING ERRCODE = '42501';
  END IF;

  IF v_instance.status = 'PAID' THEN
    RAISE EXCEPTION 'Bill is already marked as PAID' USING ERRCODE = '23505';
  END IF;

  SELECT id INTO v_existing_expense_id
  FROM public.expenses
  WHERE bill_instance_id = p_instance_id
  LIMIT 1;

  IF v_existing_expense_id IS NOT NULL THEN
    RAISE EXCEPTION 'An official expense already exists for this bill' USING ERRCODE = '23505';
  END IF;

  SELECT * INTO v_bill
  FROM public.recurring_bills
  WHERE id = v_instance.recurring_bill_id;

  v_exp_category := CASE v_bill.category::text
    WHEN 'RENT' THEN 'RENT'::public.expense_category
    WHEN 'ELECTRICITY' THEN 'ELECTRICITY'::public.expense_category
    WHEN 'WIFI' THEN 'WIFI'::public.expense_category
    WHEN 'WATER' THEN 'WATER'::public.expense_category
    WHEN 'GAS' THEN 'GAS'::public.expense_category
    ELSE 'OTHER'::public.expense_category
  END;

  UPDATE public.bill_instances
  SET
    status = 'PAID'::public.bill_instance_status,
    actual_amount_paise = p_actual_amount_paise,
    paid_at = COALESCE(p_paid_at, now()),
    updated_at = now()
  WHERE id = p_instance_id;

  SELECT ARRAY_AGG(fm.id ORDER BY fm.id)
  INTO v_active_members
  FROM public.flat_members fm
  WHERE fm.flat_id = v_instance.flat_id
    AND fm.status = 'ACTIVE';

  RETURN public._post_equal_split_expense(
    p_flat_id => v_instance.flat_id,
    p_actor_uid => v_uid,
    p_payer_member_id => COALESCE(p_payer_member_id, v_caller_member_id),
    p_amount_paise => p_actual_amount_paise,
    p_description => COALESCE(v_bill.name, 'Utility Bill'),
    p_category => v_exp_category,
    p_split_member_ids => v_active_members,
    p_occurred_at => COALESCE(p_paid_at, now()),
    p_draft_id => NULL,
    p_bill_instance_id => p_instance_id
  );
END;
$$;

REVOKE ALL ON FUNCTION public.mark_bill_instance_paid_with_expense(
  uuid, bigint, uuid, timestamptz
) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.mark_bill_instance_paid_with_expense(
  uuid, bigint, uuid, timestamptz
) FROM anon;
GRANT EXECUTE ON FUNCTION public.mark_bill_instance_paid_with_expense(
  uuid, bigint, uuid, timestamptz
) TO authenticated;
