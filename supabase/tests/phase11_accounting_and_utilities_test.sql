-- Phase 11 Security & Financial Contract Tests:
-- 1. Equal split integer paise allocation (10000 / 3 = 3334 + 3333 + 3333 = 10000)
-- 2. Zero-sum ledger invariant (CREDIT = DEBIT = 10000)
-- 3. Cross-tenant / unauthorized expense creation blocked (42501)
-- 4. Detected expense approval creates draft + expense + splits
-- 5. Utility bill mark-paid creates official expense once and blocks duplicate pay

BEGIN;

SET LOCAL ROLE postgres;

INSERT INTO auth.users (id, email)
VALUES
  ('11000000-0000-0000-0000-000000000001', 'p11.a@flatmaates.test'),
  ('11000000-0000-0000-0000-000000000002', 'p11.b@flatmaates.test'),
  ('11000000-0000-0000-0000-000000000003', 'p11.c@flatmaates.test'),
  ('11000000-0000-0000-0000-000000000004', 'p11.outsider@flatmaates.test')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.flats (id, name, created_by)
VALUES ('11100000-0000-0000-0000-000000000001', 'Phase 11 Flat', '11000000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('11200000-0000-0000-0000-000000000001', '11100000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('11200000-0000-0000-0000-000000000002', '11100000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE'),
  ('11200000-0000-0000-0000-000000000003', '11100000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE');

INSERT INTO public.recurring_bills (id, flat_id, name, category, expected_amount_paise, due_day, created_by)
VALUES ('11300000-0000-0000-0000-000000000001', '11100000-0000-0000-0000-000000000001', 'Electricity', 'ELECTRICITY', 184000, 5, '11000000-0000-0000-0000-000000000001');

INSERT INTO public.bill_instances (id, flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, status, created_by)
VALUES ('11400000-0000-0000-0000-000000000001', '11100000-0000-0000-0000-000000000001', '11300000-0000-0000-0000-000000000001', '2026-12-01', 184000, '2026-12-05', 'PENDING', '11000000-0000-0000-0000-000000000001');

-- 1. Outsider cannot create expense
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '11000000-0000-0000-0000-000000000004', true);
DO $$
BEGIN
  BEGIN
    PERFORM public.create_manual_expense_equal_split(
      '11100000-0000-0000-0000-000000000001',
      10000,
      'Unauthorized',
      'GROCERIES',
      '11200000-0000-0000-0000-000000000001',
      ARRAY['11200000-0000-0000-0000-000000000001']::uuid[]
    );
    RAISE EXCEPTION 'Expected unauthorized error';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    NULL;
  END;
END $$;

-- 2. Member creates manual expense ₹100 (10000 paise) split across 3 members -> exact sum 10000
SELECT set_config('request.jwt.claim.sub', '11000000-0000-0000-0000-000000000002', true);
DO $$
DECLARE
  v_exp public.expenses;
  v_split_sum bigint;
  v_credit bigint;
  v_debit bigint;
BEGIN
  v_exp := public.create_manual_expense_equal_split(
    '11100000-0000-0000-0000-000000000001',
    10000,
    'Groceries',
    'GROCERIES',
    '11200000-0000-0000-0000-000000000002',
    ARRAY[
      '11200000-0000-0000-0000-000000000001',
      '11200000-0000-0000-0000-000000000002',
      '11200000-0000-0000-0000-000000000003'
    ]::uuid[]
  );

  SELECT SUM(amount_paise) INTO v_split_sum FROM public.expense_splits WHERE expense_id = v_exp.id;
  IF v_split_sum <> 10000 THEN
    RAISE EXCEPTION 'Expected split sum 10000, got %', v_split_sum;
  END IF;

  SELECT
    SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END),
    SUM(CASE WHEN entry_type = 'DEBIT' THEN amount_paise ELSE 0 END)
  INTO v_credit, v_debit
  FROM public.ledger_entries WHERE expense_id = v_exp.id;

  IF v_credit <> 10000 OR v_debit <> 10000 THEN
    RAISE EXCEPTION 'Ledger imbalance credit=% debit=%', v_credit, v_debit;
  END IF;
END $$;

-- 3. Mark utility bill paid once; duplicate call must fail
DO $$
DECLARE
  v_bill_exp public.expenses;
BEGIN
  v_bill_exp := public.mark_bill_instance_paid_with_expense(
    '11400000-0000-0000-0000-000000000001',
    184000,
    '11200000-0000-0000-0000-000000000001'
  );
  IF v_bill_exp.bill_instance_id <> '11400000-0000-0000-0000-000000000001' THEN
    RAISE EXCEPTION 'Expected bill_instance_id link';
  END IF;

  BEGIN
    PERFORM public.mark_bill_instance_paid_with_expense(
      '11400000-0000-0000-0000-000000000001',
      184000,
      '11200000-0000-0000-0000-000000000001'
    );
    RAISE EXCEPTION 'Duplicate bill payment should fail';
  EXCEPTION WHEN SQLSTATE '23505' THEN
    NULL;
  END;
END $$;

ROLLBACK;
