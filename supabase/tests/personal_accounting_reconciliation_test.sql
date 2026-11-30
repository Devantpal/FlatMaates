-- personal_accounting_reconciliation_test.sql
-- Phase 6.4.8: Deterministic Personal Accounting Reconciliation & Final
-- Security Regression Suite.
-- Run inside a rolled-back transaction after migrations 001 through 031.

BEGIN;

-- ============================================================================
-- SETUP: Two flats, active members (Rahul, Devant, Amit, Neha), inactive, owner
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('d1a00000-0000-0000-0000-000000000001', 'rec_owner@flatmaates.test', '{"full_name": "Rec Owner"}'::jsonb),
  ('d1a00000-0000-0000-0000-000000000002', 'rec_rahul@flatmaates.test', '{"full_name": "Rahul"}'::jsonb),
  ('d1a00000-0000-0000-0000-000000000003', 'rec_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('d1a00000-0000-0000-0000-000000000004', 'rec_amit@flatmaates.test', '{"full_name": "Amit"}'::jsonb),
  ('d1a00000-0000-0000-0000-000000000005', 'rec_neha@flatmaates.test', '{"full_name": "Neha"}'::jsonb),
  ('d1a00000-0000-0000-0000-000000000006', 'rec_inactive@flatmaates.test', '{"full_name": "Inactive"}'::jsonb),
  ('d2b00000-0000-0000-0000-000000000001', 'rec_flatb@flatmaates.test', '{"full_name": "Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('da000000-0000-0000-0000-000000000001', 'Rec Flat A', 'd1a00000-0000-0000-0000-000000000001'),
  ('da000000-0000-0000-0000-000000000002', 'Rec Flat B', 'd2b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('db000000-0000-0000-0000-000000000001', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('db000000-0000-0000-0000-000000000002', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000002', 'MEMBER', 'ACTIVE', NULL), -- Rahul
  ('db000000-0000-0000-0000-000000000003', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL), -- Devant
  ('db000000-0000-0000-0000-000000000004', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000004', 'MEMBER', 'ACTIVE', NULL), -- Amit
  ('db000000-0000-0000-0000-000000000005', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000005', 'MEMBER', 'ACTIVE', NULL), -- Neha
  ('db000000-0000-0000-0000-000000000006', 'da000000-0000-0000-0000-000000000001', 'd1a00000-0000-0000-0000-000000000006', 'MEMBER', 'LEFT', now()),  -- Inactive
  ('db000000-0000-0000-0000-000000000007', 'da000000-0000-0000-0000-000000000002', 'd2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- ============================================================================
-- SCENARIOS A-G: ACCOUNTING RECONCILIATION & CROSS-DOMAIN ISOLATION
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'd1a00000-0000-0000-0000-000000000001', true); -- Owner

DO $$
DECLARE
  v_flat uuid := 'da000000-0000-0000-0000-000000000001';
  v_rahul uuid := 'db000000-0000-0000-0000-000000000002';
  v_devant uuid := 'db000000-0000-0000-0000-000000000003';
  v_amit uuid := 'db000000-0000-0000-0000-000000000004';
  v_neha uuid := 'db000000-0000-0000-0000-000000000005';

  v_tx1 public.personal_transactions;
  v_tx2 public.personal_transactions;
  v_tx3 public.personal_transactions;
  v_rep_a uuid;
  v_rep_b uuid;
  v_rep_m1 uuid;
  v_rep_m2 uuid;

  v_given bigint;
  v_received bigint;
  v_bal bigint;
  v_out bigint;
  v_cnt int;
  v_audit_before int;
  v_audit_after int;
  v_blocked boolean;

  -- Cross-domain counts before
  v_exp_cnt int;
  v_split_cnt int;
  v_ledger_cnt int;
  v_settle_cnt int;
  v_mbal_cnt int;
  v_stmt_cnt int;
BEGIN
  SELECT count(*) INTO v_exp_cnt FROM public.expenses WHERE flat_id = v_flat;
  SELECT count(*) INTO v_split_cnt FROM public.expense_splits es JOIN public.expenses e ON e.id = es.expense_id WHERE e.flat_id = v_flat;
  SELECT count(*) INTO v_ledger_cnt FROM public.ledger_entries WHERE flat_id = v_flat;
  SELECT count(*) INTO v_settle_cnt FROM public.settlements WHERE flat_id = v_flat;
  SELECT count(*) INTO v_mbal_cnt FROM public.member_balances WHERE flat_id = v_flat;
  SELECT count(*) INTO v_stmt_cnt FROM public.monthly_statements WHERE flat_id = v_flat;

  -- Scenario A: Basic transaction Rahul -> Devant ₹1,000 (100000 paise)
  SELECT * INTO v_tx1 FROM public.create_personal_transaction(v_flat, v_rahul, v_devant, 100000, 'Loan 1');

  SELECT money_given_paise, money_received_paise, balance_paise
  INTO v_given, v_received, v_bal
  FROM public.personal_balances WHERE flat_id = v_flat AND member_id = v_rahul;
  IF v_given <> 100000 OR v_received <> 0 OR v_bal <> -100000 THEN
    RAISE EXCEPTION 'FAIL [SCENARIO_A_RAHUL_BAL]: got %, %, %', v_given, v_received, v_bal;
  END IF;

  SELECT money_given_paise, money_received_paise, balance_paise
  INTO v_given, v_received, v_bal
  FROM public.personal_balances WHERE flat_id = v_flat AND member_id = v_devant;
  IF v_given <> 0 OR v_received <> 100000 OR v_bal <> 100000 THEN
    RAISE EXCEPTION 'FAIL [SCENARIO_A_DEVANT_BAL]: got %, %, %', v_given, v_received, v_bal;
  END IF;

  SELECT outstanding_paise INTO v_out
  FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 100000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_A_OUT]: %', v_out; END IF;

  -- Scenario B: Partial repayment ₹400 -> outstanding ₹600, tx unchanged
  v_rep_a := public.create_personal_repayment(v_flat, v_rahul, v_devant, 40000, 'Repay A');
  SELECT outstanding_paise INTO v_out
  FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 60000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_B_OUT]: %', v_out; END IF;

  -- Over-repayment ₹601 rejected without altering state or audit
  SELECT count(*) INTO v_audit_before FROM public.audit_logs WHERE flat_id = v_flat;
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(v_flat, v_rahul, v_devant, 60100);
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [OVER_REPAYMENT]'; END IF;
  SELECT count(*) INTO v_audit_after FROM public.audit_logs WHERE flat_id = v_flat;
  IF v_audit_after <> v_audit_before THEN RAISE EXCEPTION 'FAIL [OVER_REPAYMENT_AUDIT]'; END IF;

  -- Reverse direction Devant -> Rahul ₹100 rejected
  v_blocked := false;
  BEGIN
    PERFORM public.create_personal_repayment(v_flat, v_devant, v_rahul, 10000);
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [REVERSE_DIRECTION]'; END IF;

  -- Scenario C: Full repayment ₹600 -> zero-state (no outstanding row)
  v_rep_b := public.create_personal_repayment(v_flat, v_rahul, v_devant, 60000, 'Repay B');
  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [SCENARIO_C_ZERO]: % rows', v_cnt; END IF;

  -- Scenario D: Cancellation after full repayment (cancel B -> 60000, cancel A -> 100000)
  PERFORM * FROM public.cancel_personal_repayment(v_rep_b);
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 60000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_D_CANCEL_B]: %', v_out; END IF;

  -- Double-cancel B rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.cancel_personal_repayment(v_rep_b);
  EXCEPTION WHEN SQLSTATE 'P0001' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DOUBLE_CANCEL]'; END IF;

  PERFORM * FROM public.cancel_personal_repayment(v_rep_a);
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 100000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_D_CANCEL_A]: %', v_out; END IF;

  -- Scenario E: Multiple transactions (₹1000 + ₹500 = ₹1500; repay ₹700 -> ₹800; repay ₹800 -> ₹0)
  SELECT * INTO v_tx2 FROM public.create_personal_transaction(v_flat, v_rahul, v_devant, 50000, 'Loan 2');
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 150000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_E_SUM]: %', v_out; END IF;

  v_rep_m1 := public.create_personal_repayment(v_flat, v_rahul, v_devant, 70000, 'Multi 1');
  SELECT outstanding_paise INTO v_out FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_out <> 80000 THEN RAISE EXCEPTION 'FAIL [SCENARIO_E_AFTER_700]: %', v_out; END IF;

  v_rep_m2 := public.create_personal_repayment(v_flat, v_rahul, v_devant, 80000, 'Multi 2');
  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances
  WHERE flat_id = v_flat AND debtor_member_id = v_rahul AND creditor_member_id = v_devant;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [SCENARIO_E_ZERO]: %', v_cnt; END IF;

  -- Scenario F: Multiple counterparties remain separate (not netted)
  PERFORM * FROM public.create_personal_transaction(v_flat, v_amit, v_devant, 50000, 'Amit->Devant');
  SELECT * INTO v_tx3 FROM public.create_personal_transaction(v_flat, v_devant, v_neha, 30000, 'Devant->Neha');
  -- Cancel tx3 and re-create to also verify PERSONAL_TRANSACTION_CANCELLED audit
  PERFORM * FROM public.cancel_personal_transaction(v_tx3.id);
  PERFORM * FROM public.create_personal_transaction(v_flat, v_devant, v_neha, 30000, 'Devant->Neha 2');

  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances WHERE flat_id = v_flat;
  IF v_cnt <> 2 THEN RAISE EXCEPTION 'FAIL [SCENARIO_F_COUNT]: expected 2 separate rows, got %', v_cnt; END IF;

  -- Cross-domain isolation check: 0 shared-ledger rows touched
  IF (SELECT count(*) FROM public.expenses WHERE flat_id = v_flat) <> v_exp_cnt
     OR (SELECT count(*) FROM public.expense_splits es JOIN public.expenses e ON e.id = es.expense_id WHERE e.flat_id = v_flat) <> v_split_cnt
     OR (SELECT count(*) FROM public.ledger_entries WHERE flat_id = v_flat) <> v_ledger_cnt
     OR (SELECT count(*) FROM public.settlements WHERE flat_id = v_flat) <> v_settle_cnt
     OR (SELECT count(*) FROM public.member_balances WHERE flat_id = v_flat) <> v_mbal_cnt
     OR (SELECT count(*) FROM public.monthly_statements WHERE flat_id = v_flat) <> v_stmt_cnt THEN
    RAISE EXCEPTION 'FAIL [CROSS_DOMAIN_ISOLATION]: shared domain mutated';
  END IF;

  -- Audit events check: all 4 event types present
  IF (SELECT count(DISTINCT action) FROM public.audit_logs
      WHERE flat_id = v_flat
        AND action IN (
          'PERSONAL_TRANSACTION_CREATED',
          'PERSONAL_TRANSACTION_CANCELLED',
          'PERSONAL_REPAYMENT_CREATED',
          'PERSONAL_REPAYMENT_CANCELLED'
        )) <> 4 THEN
    RAISE EXCEPTION 'FAIL [AUDIT_EVENTS]: missing expected audit event types';
  END IF;

  -- Direct audit_logs INSERT by unauthorized / cross-tenant / spoofed actor blocked
  v_blocked := false;
  BEGIN
    -- Spoofed actor_user_id by Flat A owner
    INSERT INTO public.audit_logs (flat_id, actor_user_id, action, entity_type, entity_id)
    VALUES (v_flat, 'd1a00000-0000-0000-0000-000000000002', 'FAKE_EVENT', 'personal_repayment', v_rep_a);
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [AUDIT_SPOOFED_ACTOR]'; END IF;

  RAISE NOTICE 'PASS [RECONCILIATION_AND_ISOLATION]';
END $$;

-- Cross-tenant audit_logs & personal_outstanding_balances isolation
SELECT set_config('request.jwt.claim.sub', 'd2b00000-0000-0000-0000-000000000001', true); -- Flat B Owner
DO $$
DECLARE
  v_flat uuid := 'da000000-0000-0000-0000-000000000001';
  v_blocked boolean := false;
  v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.audit_logs WHERE flat_id = v_flat;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_AUDIT_READ]'; END IF;

  SELECT count(*) INTO v_cnt FROM public.personal_outstanding_balances WHERE flat_id = v_flat;
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_OUTSTANDING_READ]'; END IF;

  BEGIN
    INSERT INTO public.audit_logs (flat_id, actor_user_id, action, entity_type, entity_id)
    VALUES (v_flat, 'd2b00000-0000-0000-0000-000000000001', 'FAKE_EVENT', 'personal_repayment', '00000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_AUDIT_INSERT]'; END IF;
END $$;

-- ============================================================================
-- VIEW INTEGRITY: READ-ONLY VIEWS BLOCK DIRECT WRITES
-- ============================================================================
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    DELETE FROM public.personal_outstanding_balances;
  EXCEPTION WHEN insufficient_privilege OR SQLSTATE '55000' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [VIEW_DELETE]'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.personal_balances;
  EXCEPTION WHEN insufficient_privilege OR SQLSTATE '55000' THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [BAL_VIEW_DELETE]'; END IF;

  RAISE NOTICE 'PASS [VIEW_READ_ONLY]';
END $$;

ROLLBACK;
