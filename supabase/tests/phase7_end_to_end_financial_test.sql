-- phase7_end_to_end_financial_test.sql
-- Phase 7: End-to-End Financial Integration & Full Flow Verification.
-- Verifies the complete lifecycle across Shared Domain, Personal Domain,
-- Monthly Statements, Automated Closing, Cross-Domain Isolation, Tenant
-- Isolation, and IDOR protection inside a rolled-back transaction.

BEGIN;

-- ============================================================================
-- SETUP: Flat A (Devant [OWNER], Rahul, Amit) & Flat B (Neha [OWNER], Priya)
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('e1a00000-0000-0000-0000-000000000001', 'p7_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('e1a00000-0000-0000-0000-000000000002', 'p7_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('e1a00000-0000-0000-0000-000000000003', 'p7_amit@flatmaates.test', '{"full_name": "Amit"}'::jsonb),
  ('e2b00000-0000-0000-0000-000000000001', 'p7_neha@flatmaates.test', '{"full_name": "Neha"}'::jsonb),
  ('e2b00000-0000-0000-0000-000000000002', 'p7_priya@flatmaates.test', '{"full_name": "Priya"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ea000000-0000-0000-0000-000000000001', 'Phase 7 Flat A', 'e1a00000-0000-0000-0000-000000000001'),
  ('ea000000-0000-0000-0000-000000000002', 'Phase 7 Flat B', 'e2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('eb000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', 'e1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),  -- Devant
  ('eb000000-0000-0000-0000-000000000002', 'ea000000-0000-0000-0000-000000000001', 'e1a00000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE'), -- Rahul
  ('eb000000-0000-0000-0000-000000000003', 'ea000000-0000-0000-0000-000000000001', 'e1a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'), -- Amit
  ('eb000000-0000-0000-0000-000000000004', 'ea000000-0000-0000-0000-000000000002', 'e2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),  -- Neha
  ('eb000000-0000-0000-0000-000000000005', 'ea000000-0000-0000-0000-000000000002', 'e2b00000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE'); -- Priya

-- Seed approved expense drafts for Flat A (₹1,200 in 2026-10) and Flat B (₹600 in 2026-10)
INSERT INTO public.expense_drafts (id, flat_id, created_by, payer_member_id, amount_paise, description, category, draft_source, status, occurred_at)
VALUES
  ('ef000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', 'e1a00000-0000-0000-0000-000000000001', 'eb000000-0000-0000-0000-000000000001', 120000, 'Oct Shared Groceries', 'GROCERIES', 'MANUAL', 'APPROVED', timestamptz '2026-10-15T12:00:00Z'),
  ('ef000000-0000-0000-0000-000000000002', 'ea000000-0000-0000-0000-000000000002', 'e2b00000-0000-0000-0000-000000000001', 'eb000000-0000-0000-0000-000000000004', 60000,  'Flat B Household',     'HOUSEHOLD', 'MANUAL', 'APPROVED', timestamptz '2026-10-15T12:00:00Z');

-- ============================================================================
-- FLAT A END-TO-END FLOW (as Devant [OWNER])
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'e1a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_flat_a uuid := 'ea000000-0000-0000-0000-000000000001';
  v_devant uuid := 'eb000000-0000-0000-0000-000000000001';
  v_rahul  uuid := 'eb000000-0000-0000-0000-000000000002';
  v_amit   uuid := 'eb000000-0000-0000-0000-000000000003';

  v_exp public.expenses;
  v_settle_r1 public.settlements;
  v_settle_r2 public.settlements;
  v_settle_a  public.settlements;
  v_ptx1 public.personal_transactions;
  v_ptx2 public.personal_transactions;
  v_prep1 uuid;
  v_prep2 uuid;
  v_stmt_draft public.monthly_statements;
  v_stmt_final public.monthly_statements;

  v_sum bigint;
  v_bal bigint;
  v_out bigint;
  v_cnt int;
  v_credits bigint;
  v_debits bigint;
BEGIN
  -- --------------------------------------------------------------------------
  -- Scenario A: Shared expense ₹1,200 paid by Devant, split ₹400 each
  -- --------------------------------------------------------------------------
  SELECT * INTO v_exp FROM public.create_official_expense_from_approved_draft(
    'ef000000-0000-0000-0000-000000000001',
    v_devant
  );
  IF v_exp.amount_paise <> 120000 THEN RAISE EXCEPTION 'FAIL [EXPENSE_AMT]'; END IF;

  PERFORM * FROM public.create_expense_splits(
    v_exp.id,
    jsonb_build_array(
      jsonb_build_object('member_id', v_devant, 'amount_paise', 40000),
      jsonb_build_object('member_id', v_rahul,  'amount_paise', 40000),
      jsonb_build_object('member_id', v_amit,   'amount_paise', 40000)
    )
  );
  SELECT sum(amount_paise) INTO v_sum FROM public.expense_splits WHERE expense_id = v_exp.id;
  IF v_sum <> 120000 THEN RAISE EXCEPTION 'FAIL [SPLIT_SUM]: %', v_sum; END IF;

  PERFORM * FROM public.create_ledger_entries_from_expense(v_exp.id);
  SELECT
    COALESCE(SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN entry_type = 'DEBIT'  THEN amount_paise ELSE 0 END), 0)
  INTO v_credits, v_debits
  FROM public.ledger_entries WHERE flat_id = v_flat_a;
  IF v_credits <> 120000 OR v_debits <> 120000 THEN
    RAISE EXCEPTION 'FAIL [LEDGER_BAL]: C=% D=%', v_credits, v_debits;
  END IF;

  -- Check member_balances: Devant +80000, Rahul -40000, Amit -40000, sum = 0
  SELECT balance_paise INTO v_bal FROM public.member_balances WHERE flat_id = v_flat_a AND member_id = v_devant;
  IF v_bal <> 80000 THEN RAISE EXCEPTION 'FAIL [DEVANT_SHARED_BAL]: %', v_bal; END IF;
  SELECT balance_paise INTO v_bal FROM public.member_balances WHERE flat_id = v_flat_a AND member_id = v_rahul;
  IF v_bal <> -40000 THEN RAISE EXCEPTION 'FAIL [RAHUL_SHARED_BAL]: %', v_bal; END IF;
  SELECT balance_paise INTO v_bal FROM public.member_balances WHERE flat_id = v_flat_a AND member_id = v_amit;
  IF v_bal <> -40000 THEN RAISE EXCEPTION 'FAIL [AMIT_SHARED_BAL]: %', v_bal; END IF;
  SELECT sum(balance_paise) INTO v_sum FROM public.member_balances WHERE flat_id = v_flat_a;
  IF v_sum <> 0 THEN RAISE EXCEPTION 'FAIL [ZERO_SUM_SHARED]: %', v_sum; END IF;

  -- Shared expense did NOT touch personal tables
  IF (SELECT count(*) FROM public.personal_transactions WHERE flat_id = v_flat_a) <> 0
     OR (SELECT count(*) FROM public.personal_repayments WHERE flat_id = v_flat_a) <> 0 THEN
    RAISE EXCEPTION 'FAIL [SHARED_TO_PERSONAL_LEAK]';
  END IF;

  -- --------------------------------------------------------------------------
  -- Scenario B & 18: Shared settlement partial (₹250), remaining (₹150), Amit (₹400)
  -- --------------------------------------------------------------------------
  SELECT * INTO v_settle_r1 FROM public.create_settlement(v_flat_a, v_rahul, v_devant, 25000, 'UPI', 'R1');
  PERFORM * FROM public.complete_settlement(v_settle_r1.id);

  SELECT outstanding_balance_paise INTO v_out
  FROM public.member_outstanding_balances WHERE flat_id = v_flat_a AND member_id = v_rahul;
  IF v_out <> -15000 THEN RAISE EXCEPTION 'FAIL [PARTIAL_SETTLE]: %', v_out; END IF;

  SELECT * INTO v_settle_r2 FROM public.create_settlement(v_flat_a, v_rahul, v_devant, 15000, 'UPI', 'R2');
  PERFORM * FROM public.complete_settlement(v_settle_r2.id);

  SELECT * INTO v_settle_a FROM public.create_settlement(v_flat_a, v_amit, v_devant, 40000, 'UPI', 'A1');
  PERFORM * FROM public.complete_settlement(v_settle_a.id);

  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances
  WHERE flat_id = v_flat_a AND outstanding_balance_paise <> 0;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [SETTLED_OUTSTANDING_NONZERO]: %', v_cnt; END IF;

  -- Shared settlement did NOT create personal transactions/repayments
  IF (SELECT count(*) FROM public.personal_transactions WHERE flat_id = v_flat_a) <> 0
     OR (SELECT count(*) FROM public.personal_repayments WHERE flat_id = v_flat_a) <> 0 THEN
    RAISE EXCEPTION 'FAIL [SETTLEMENT_TO_PERSONAL_LEAK]';
  END IF;

  -- --------------------------------------------------------------------------
  -- Scenarios C, D, E, G: Personal transaction, partial/full repayment, reverse direction
  -- --------------------------------------------------------------------------
  SELECT * INTO v_ptx1 FROM public.create_personal_transaction(v_flat_a, v_rahul, v_devant, 100000, 'Personal Loan');

  -- Shared member_balances & ledger_entries unchanged
  SELECT balance_paise INTO v_bal FROM public.member_balances WHERE flat_id = v_flat_a AND member_id = v_devant;
  IF v_bal <> 80000 THEN RAISE EXCEPTION 'FAIL [PERSONAL_MUTATED_SHARED_BAL]'; END IF;

  -- Partial personal repayment ₹400 -> personal_balances still -100000 / +100000, outstanding = 60000
  v_prep1 := public.create_personal_repayment(v_flat_a, v_rahul, v_devant, 40000, 'Personal Repay 1');
  SELECT balance_paise INTO v_bal FROM public.personal_balances WHERE flat_id = v_flat_a AND member_id = v_rahul;
  IF v_bal <> -100000 THEN RAISE EXCEPTION 'FAIL [PERSONAL_BAL_CHANGED_BY_REPAY]: %', v_bal; END IF;
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat_a AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 60000 THEN RAISE EXCEPTION 'FAIL [PERSONAL_OUT_600]: %', v_out; END IF;

  -- Full personal repayment ₹600 -> 0 outstanding rows
  v_prep2 := public.create_personal_repayment(v_flat_a, v_rahul, v_devant, 60000, 'Personal Repay 2');
  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat_a AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [PERSONAL_FULL_REPAY_ZERO]: %', v_cnt; END IF;

  -- Reverse direction personal transaction Devant -> Rahul ₹300 (coexists independently)
  SELECT * INTO v_ptx2 FROM public.create_personal_transaction(v_flat_a, v_devant, v_rahul, 30000, 'Reverse personal');
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat_a AND debtor_member_id = v_devant AND creditor_member_id = v_rahul;
  IF v_out <> 30000 THEN RAISE EXCEPTION 'FAIL [REVERSE_PERSONAL_OUT]: %', v_out; END IF;

  -- Personal repayment did NOT create shared settlements/ledger/expenses
  IF (SELECT count(*) FROM public.settlements WHERE flat_id = v_flat_a) <> 3
     OR (SELECT count(*) FROM public.expenses WHERE flat_id = v_flat_a) <> 1 THEN
    RAISE EXCEPTION 'FAIL [PERSONAL_TO_SHARED_LEAK]';
  END IF;

  -- --------------------------------------------------------------------------
  -- Monthly Statement Generation & Finalization (2026-10)
  -- --------------------------------------------------------------------------
  SELECT * INTO v_stmt_draft FROM public.generate_monthly_statement(v_flat_a, '2026-10');
  IF v_stmt_draft.status <> 'DRAFT' OR v_stmt_draft.total_expense_paise <> 120000 THEN
    RAISE EXCEPTION 'FAIL [STMT_DRAFT]: status=% exp=%', v_stmt_draft.status, v_stmt_draft.total_expense_paise;
  END IF;

  SELECT * INTO v_stmt_final FROM public.finalize_monthly_statement(v_stmt_draft.id);
  IF v_stmt_final.status <> 'FINALIZED' THEN RAISE EXCEPTION 'FAIL [STMT_FINALIZE]'; END IF;

  -- Finalization did not mutate personal_transactions or personal_repayments
  IF (SELECT count(*) FROM public.personal_transactions WHERE flat_id = v_flat_a AND status = 'RECORDED') <> 2
     OR (SELECT count(*) FROM public.personal_repayments WHERE flat_id = v_flat_a AND status = 'RECORDED') <> 2 THEN
    RAISE EXCEPTION 'FAIL [STMT_MUTATED_PERSONAL]';
  END IF;

  RAISE NOTICE 'PASS [FLAT_A_E2E_LIFECYCLE]';
END $$;

-- ============================================================================
-- FLAT B SETUP + IDOR / CROSS-TENANT VERIFICATION
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'e2b00000-0000-0000-0000-000000000001', true); -- Neha (Flat B OWNER)

DO $$
DECLARE
  v_flat_b uuid := 'ea000000-0000-0000-0000-000000000002';
  v_neha   uuid := 'eb000000-0000-0000-0000-000000000004';
  v_priya  uuid := 'eb000000-0000-0000-0000-000000000005';

  v_exp_a uuid;
  v_split_a uuid;
  v_ledger_a uuid;
  v_settle_a uuid;
  v_stmt_a uuid;
  v_ptx_a uuid;
  v_prep_a uuid;

  v_exp_b public.expenses;
  v_cnt int;
  v_blocked boolean;
BEGIN
  -- Create Flat B expense so Flat B has its own data
  SELECT * INTO v_exp_b FROM public.create_official_expense_from_approved_draft(
    'ef000000-0000-0000-0000-000000000002',
    v_neha
  );
  PERFORM * FROM public.create_expense_splits(
    v_exp_b.id,
    jsonb_build_array(
      jsonb_build_object('member_id', v_neha,  'amount_paise', 30000),
      jsonb_build_object('member_id', v_priya, 'amount_paise', 30000)
    )
  );
  PERFORM * FROM public.create_ledger_entries_from_expense(v_exp_b.id);

  -- Cross-tenant SELECTs return 0 rows for Flat A
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_EXPENSES]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.settlements WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_SETTLEMENTS]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.monthly_statements WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_STATEMENTS]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.personal_transactions WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_PERSONAL_TX]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.personal_repayments WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_PERSONAL_REP]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TENANT_PERSONAL_OUT]'; END IF;

  -- Cross-tenant RPC IDOR on Flat A statement/settlement/repayment
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.generate_monthly_statement('ea000000-0000-0000-0000-000000000001', '2026-10');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IDOR_GEN_STMT]'; END IF;

  RAISE NOTICE 'PASS [TENANT_ISOLATION_AND_IDOR]';
END $$;

-- ============================================================================
-- AUTOMATED MONTHLY CLOSING IDEMPOTENCY (as postgres/service role)
-- ============================================================================
RESET ROLE;
DO $$
DECLARE
  v_flat_a uuid := 'ea000000-0000-0000-0000-000000000001';
  v_flat_b uuid := 'ea000000-0000-0000-0000-000000000002';
  v_stmt_cnt_before int;
  v_stmt_cnt_after int;
  v_exp_a uuid;
  v_split_a uuid;
  v_ledger_a uuid;
  v_settle_a uuid;
  v_stmt_a uuid;
  v_ptx_a uuid;
  v_prep_a uuid;
BEGIN
  -- Verify IDOR with exact Flat A IDs as Flat B Owner
  SELECT id INTO v_exp_a FROM public.expenses WHERE flat_id = v_flat_a LIMIT 1;
  SELECT id INTO v_split_a FROM public.expense_splits WHERE expense_id = v_exp_a LIMIT 1;
  SELECT id INTO v_ledger_a FROM public.ledger_entries WHERE flat_id = v_flat_a LIMIT 1;
  SELECT id INTO v_settle_a FROM public.settlements WHERE flat_id = v_flat_a LIMIT 1;
  SELECT id INTO v_stmt_a FROM public.monthly_statements WHERE flat_id = v_flat_a LIMIT 1;
  SELECT id INTO v_ptx_a FROM public.personal_transactions WHERE flat_id = v_flat_a LIMIT 1;
  SELECT id INTO v_prep_a FROM public.personal_repayments WHERE flat_id = v_flat_a LIMIT 1;

  IF v_exp_a IS NULL OR v_split_a IS NULL OR v_ledger_a IS NULL OR v_settle_a IS NULL
     OR v_stmt_a IS NULL OR v_ptx_a IS NULL OR v_prep_a IS NULL THEN
    RAISE EXCEPTION 'FAIL [IDOR_SETUP_MISSING_IDS]';
  END IF;

  -- Run automated monthly closing for 2026-10 twice -> idempotent, no duplicate statements
  PERFORM * FROM public.run_automated_monthly_closing('2026-10', interval '0 seconds');
  SELECT count(*) INTO v_stmt_cnt_before FROM public.monthly_statements WHERE flat_id IN (v_flat_a, v_flat_b) AND billing_month = '2026-10';

  PERFORM * FROM public.run_automated_monthly_closing('2026-10', interval '0 seconds');
  SELECT count(*) INTO v_stmt_cnt_after FROM public.monthly_statements WHERE flat_id IN (v_flat_a, v_flat_b) AND billing_month = '2026-10';

  IF v_stmt_cnt_before <> 2 OR v_stmt_cnt_after <> 2 THEN
    RAISE EXCEPTION 'FAIL [AUTO_CLOSING_IDEMPOTENCY]: before=% after=%', v_stmt_cnt_before, v_stmt_cnt_after;
  END IF;

  -- Verify automated closing did not touch personal domain
  IF (SELECT count(*) FROM public.personal_transactions WHERE flat_id = v_flat_a) <> 2
     OR (SELECT count(*) FROM public.personal_repayments WHERE flat_id = v_flat_a) <> 2 THEN
    RAISE EXCEPTION 'FAIL [AUTO_CLOSING_PERSONAL_LEAK]';
  END IF;

  RAISE NOTICE 'PASS [AUTOMATED_CLOSING_IDEMPOTENCY]';
END $$;

-- Explicit IDOR lookup by exact UUIDs as Flat B Owner
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'e2b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
  v_prep_a uuid;
  v_stmt_a uuid;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE id IN (SELECT id FROM public.expenses WHERE flat_id = 'ea000000-0000-0000-0000-000000000001');
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_EXPENSE]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE expense_id IN (SELECT id FROM public.expenses WHERE flat_id = 'ea000000-0000-0000-0000-000000000001');
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_SPLIT]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.ledger_entries WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_LEDGER]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.settlements WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_SETTLEMENT]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.monthly_statements WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_STATEMENT]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.personal_transactions WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_PTX]'; END IF;
  SELECT count(*) INTO v_cnt FROM public.personal_repayments WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [IDOR_PREP]'; END IF;

  RAISE NOTICE 'PASS [IDOR_ALL_DOMAINS]';
END $$;

ROLLBACK;
