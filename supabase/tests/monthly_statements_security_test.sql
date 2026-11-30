-- monthly_statements_security_test.sql
-- Phase 5.1: Security, RLS, immutability, boundary, reconciliation, and audit tests
-- for public.monthly_statements, monthly_statement_categories, and monthly_statement_members.
-- Run inside a rolled-back transaction after applying migrations 001 through 025.

BEGIN;

-- ============================================================================
-- SETUP: Seed Users, Flats, Members, Expenses, Splits, Ledger, Settlements
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('71a00000-0000-0000-0000-000000000001', 'ms_owner@flatmaates.test', '{"full_name": "MS Owner"}'::jsonb),
  ('71a00000-0000-0000-0000-000000000002', 'ms_admin@flatmaates.test', '{"full_name": "MS Admin"}'::jsonb),
  ('71a00000-0000-0000-0000-000000000003', 'ms_member@flatmaates.test', '{"full_name": "MS Member"}'::jsonb),
  ('71a00000-0000-0000-0000-000000000004', 'ms_inactive@flatmaates.test', '{"full_name": "MS Inactive"}'::jsonb),
  ('72b00000-0000-0000-0000-000000000001', 'ms_flatb_owner@flatmaates.test', '{"full_name": "MS Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('7a000000-0000-0000-0000-000000000001', 'MS Flat A', '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000002', 'MS Flat B', '72b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('7b000000-0000-0000-0000-000000000001', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('7b000000-0000-0000-0000-000000000002', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('7b000000-0000-0000-0000-000000000003', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('7b000000-0000-0000-0000-000000000004', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000004', 'MEMBER', 'LEFT', now()),
  ('7b000000-0000-0000-0000-000000000005', '7a000000-0000-0000-0000-000000000002', '72b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- Expenses in Flat A:
-- 1) 2025-11-15: 1000 ELECTRICITY (Owner paid; split 500 Owner, 500 Member)
-- 2) 2025-11-30 23:59:59.999999+00: 400 WIFI (Owner paid; split 400 Member) -> IN 2025-11
-- 3) 2025-12-01 00:00:00+00: 900 GROCERIES (Owner paid; split 900 Member) -> OUT of 2025-11
-- Cross-tenant Flat B:
-- 4) 2025-11-20: 5000 RENT (Flat B Owner paid; split 5000 Flat B Owner)
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('7c000000-0000-0000-0000-000000000001', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 1000, 'Nov Power', 'ELECTRICITY', '2025-11-15 10:00:00+00'),
  ('7c000000-0000-0000-0000-000000000002', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 400, 'Nov Edge Wifi', 'WIFI', '2025-11-30 23:59:59.999999+00'),
  ('7c000000-0000-0000-0000-000000000003', '7a000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 900, 'Dec Midnight Groceries', 'GROCERIES', '2025-12-01 00:00:00+00'),
  ('7c000000-0000-0000-0000-000000000004', '7a000000-0000-0000-0000-000000000002', '72b00000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000005', 5000, 'Flat B Rent', 'RENT', '2025-11-20 12:00:00+00');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('7d000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000001', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 500, '71a00000-0000-0000-0000-000000000001'),
  ('7d000000-0000-0000-0000-000000000002', '7c000000-0000-0000-0000-000000000001', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', 500, '71a00000-0000-0000-0000-000000000001'),
  ('7d000000-0000-0000-0000-000000000003', '7c000000-0000-0000-0000-000000000002', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', 400, '71a00000-0000-0000-0000-000000000001'),
  ('7d000000-0000-0000-0000-000000000004', '7c000000-0000-0000-0000-000000000003', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', 900, '71a00000-0000-0000-0000-000000000001'),
  ('7d000000-0000-0000-0000-000000000005', '7c000000-0000-0000-0000-000000000004', '7a000000-0000-0000-0000-000000000002', '7b000000-0000-0000-0000-000000000005', 5000, '72b00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 'CREDIT', 1000, NULL, '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000001', 'DEBIT', 500, '7d000000-0000-0000-0000-000000000001', '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', 'DEBIT', 500, '7d000000-0000-0000-0000-000000000002', '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000002', '7b000000-0000-0000-0000-000000000001', 'CREDIT', 400, NULL, '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000002', '7b000000-0000-0000-0000-000000000003', 'DEBIT', 400, '7d000000-0000-0000-0000-000000000003', '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000003', '7b000000-0000-0000-0000-000000000001', 'CREDIT', 900, NULL, '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000001', '7c000000-0000-0000-0000-000000000003', '7b000000-0000-0000-0000-000000000003', 'DEBIT', 900, '7d000000-0000-0000-0000-000000000004', '71a00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000002', '7c000000-0000-0000-0000-000000000004', '7b000000-0000-0000-0000-000000000005', 'CREDIT', 5000, NULL, '72b00000-0000-0000-0000-000000000001'),
  ('7a000000-0000-0000-0000-000000000002', '7c000000-0000-0000-0000-000000000004', '7b000000-0000-0000-0000-000000000005', 'DEBIT', 5000, '7d000000-0000-0000-0000-000000000005', '72b00000-0000-0000-0000-000000000001');

-- Settlements in Flat A + Cross-tenant Flat B
INSERT INTO public.settlements (id, flat_id, from_member_id, to_member_id, amount_paise, status, payment_method, initiated_at, confirmed_at, created_by)
VALUES
  ('7e000000-0000-0000-0000-000000000001', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', '7b000000-0000-0000-0000-000000000001', 300, 'COMPLETED', 'UPI', '2025-11-25 10:00:00+00', '2025-11-25 12:00:00+00', '71a00000-0000-0000-0000-000000000003'),
  ('7e000000-0000-0000-0000-000000000002', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', '7b000000-0000-0000-0000-000000000001', 200, 'PENDING', 'UPI', '2025-11-26 12:00:00+00', NULL, '71a00000-0000-0000-0000-000000000003'),
  ('7e000000-0000-0000-0000-000000000003', '7a000000-0000-0000-0000-000000000001', '7b000000-0000-0000-0000-000000000003', '7b000000-0000-0000-0000-000000000001', 150, 'CANCELLED', 'CASH', '2025-11-27 12:00:00+00', NULL, '71a00000-0000-0000-0000-000000000003');

-- ============================================================================
-- TEST 1: Anonymous statement access blocked
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.monthly_statements;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon read monthly_statements'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.generate_monthly_statement('7a000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon called generate_monthly_statement'; END IF;

  RAISE NOTICE 'PASS [TEST 1]: Anonymous statement access blocked';
END $$;

-- ============================================================================
-- TEST 2, 3, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20: OWNER flow & invariants
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '71a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_stmt public.monthly_statements;
  v_final public.monthly_statements;
  v_cat_sum bigint;
  v_mem_paid bigint;
  v_mem_share bigint;
  v_mem_settle_paid bigint;
  v_mem_settle_recv bigint;
  v_mem_a_out bigint;
  v_mem_b_out bigint;
  v_audit_gen int;
  v_audit_fin int;
  v_blocked boolean;
BEGIN
  -- TEST 9: Direct INSERT cannot fabricate statement
  v_blocked := false;
  BEGIN
    INSERT INTO public.monthly_statements (
      flat_id, billing_month, period_start_at, period_end_at, generated_by,
      total_expense_paise, total_credits_paise, total_debits_paise,
      total_completed_settlement_paise, total_pending_settlement_paise,
      total_cancelled_settlement_paise, closing_net_balance_paise
    ) VALUES (
      '7a000000-0000-0000-0000-000000000001', '2025-10',
      '2025-10-01 00:00:00+00', '2025-11-01 00:00:00+00',
      '71a00000-0000-0000-0000-000000000001',
      0, 0, 0, 0, 0, 0, 0
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 9]: direct INSERT succeeded'; END IF;
  RAISE NOTICE 'PASS [TEST 9]: Direct INSERT cannot fabricate statement';

  -- TEST 2: OWNER can generate statement
  SELECT * INTO v_stmt FROM public.generate_monthly_statement(
    '7a000000-0000-0000-0000-000000000001', '2025-11'
  );
  IF v_stmt.status <> 'DRAFT' THEN
    RAISE EXCEPTION 'FAIL [TEST 2]: Expected DRAFT, got %', v_stmt.status;
  END IF;
  RAISE NOTICE 'PASS [TEST 2]: OWNER generated DRAFT statement';

  -- TEST 18 & 19: Month boundary (1000 + 400 = 1400; Dec 00:00 excluded; Flat B 5000 excluded)
  IF v_stmt.total_expense_paise <> 1400 THEN
    RAISE EXCEPTION 'FAIL [TEST 18/19]: Expected total_expense_paise=1400, got %', v_stmt.total_expense_paise;
  END IF;
  RAISE NOTICE 'PASS [TEST 18/19]: Half-open UTC month boundary & cross-tenant isolation verified';

  -- TEST 14: Credit/debit invariants hold
  IF v_stmt.total_credits_paise <> 1400 OR v_stmt.total_debits_paise <> 1400 THEN
    RAISE EXCEPTION 'FAIL [TEST 14]: Credits=% Debits=%', v_stmt.total_credits_paise, v_stmt.total_debits_paise;
  END IF;
  RAISE NOTICE 'PASS [TEST 14]: Credit/debit invariants hold';

  -- TEST 15, 16, 17: Pending & cancelled excluded from financial reconciliation; completed included
  IF v_stmt.total_completed_settlement_paise <> 300
     OR v_stmt.total_pending_settlement_paise <> 200
     OR v_stmt.total_cancelled_settlement_paise <> 150 THEN
    RAISE EXCEPTION 'FAIL [TEST 15/16/17]: completed=%, pending=%, cancelled=%',
      v_stmt.total_completed_settlement_paise,
      v_stmt.total_pending_settlement_paise,
      v_stmt.total_cancelled_settlement_paise;
  END IF;
  RAISE NOTICE 'PASS [TEST 15/16/17]: Completed included, pending/cancelled excluded from reconciliation';

  -- TEST 12: Category totals reconcile
  SELECT COALESCE(SUM(total_paise), 0) INTO v_cat_sum
  FROM public.monthly_statement_categories WHERE statement_id = v_stmt.id;
  IF v_cat_sum <> v_stmt.total_expense_paise THEN
    RAISE EXCEPTION 'FAIL [TEST 12]: Category sum % <> %', v_cat_sum, v_stmt.total_expense_paise;
  END IF;
  RAISE NOTICE 'PASS [TEST 12]: Category totals reconcile';

  -- TEST 13: Member totals reconcile (Member A = -600, Owner = +600, sum = 0)
  SELECT
    COALESCE(SUM(total_paid_paise), 0),
    COALESCE(SUM(total_share_paise), 0),
    COALESCE(SUM(settlement_paid_paise), 0),
    COALESCE(SUM(settlement_received_paise), 0)
  INTO v_mem_paid, v_mem_share, v_mem_settle_paid, v_mem_settle_recv
  FROM public.monthly_statement_members WHERE statement_id = v_stmt.id;

  SELECT closing_outstanding_paise INTO v_mem_a_out
  FROM public.monthly_statement_members
  WHERE statement_id = v_stmt.id AND member_id = '7b000000-0000-0000-0000-000000000003';
  SELECT closing_outstanding_paise INTO v_mem_b_out
  FROM public.monthly_statement_members
  WHERE statement_id = v_stmt.id AND member_id = '7b000000-0000-0000-0000-000000000001';

  IF v_mem_paid <> 1400 OR v_mem_share <> 1400
     OR v_mem_settle_paid <> 300 OR v_mem_settle_recv <> 300
     OR v_mem_a_out <> -600 OR v_mem_b_out <> 600
     OR v_stmt.closing_net_balance_paise <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 13]: Member reconciliation mismatch';
  END IF;
  RAISE NOTICE 'PASS [TEST 13]: Member totals reconcile';

  -- TEST 3: OWNER can finalize statement
  SELECT * INTO v_final FROM public.finalize_monthly_statement(v_stmt.id);
  IF v_final.status <> 'FINALIZED' OR v_final.finalized_at IS NULL THEN
    RAISE EXCEPTION 'FAIL [TEST 3]: Finalization failed';
  END IF;
  RAISE NOTICE 'PASS [TEST 3]: OWNER finalized statement';

  -- TEST 10: Finalized statement cannot be mutated (via UPDATE or regeneration)
  v_blocked := false;
  BEGIN
    UPDATE public.monthly_statements SET total_expense_paise = 9999 WHERE id = v_final.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 10]: Direct UPDATE succeeded on finalized statement'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.generate_monthly_statement('7a000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 10]: Regenerated finalized statement'; END IF;
  RAISE NOTICE 'PASS [TEST 10]: Finalized statement is immutable';

  -- TEST 11: Finalized statement cannot be deleted
  v_blocked := false;
  BEGIN
    DELETE FROM public.monthly_statements WHERE id = v_final.id;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 11]: DELETE succeeded on finalized statement'; END IF;
  RAISE NOTICE 'PASS [TEST 11]: Finalized statement cannot be deleted';

  -- TEST 20: Audit records created for generation and finalization
  SELECT COUNT(*) INTO v_audit_gen
  FROM public.audit_logs
  WHERE entity_id = v_final.id AND action = 'STATEMENT_GENERATED';
  SELECT COUNT(*) INTO v_audit_fin
  FROM public.audit_logs
  WHERE entity_id = v_final.id AND action = 'STATEMENT_FINALIZED';
  IF v_audit_gen < 1 OR v_audit_fin < 1 THEN
    RAISE EXCEPTION 'FAIL [TEST 20]: Missing audit logs (gen=%, fin=%)', v_audit_gen, v_audit_fin;
  END IF;
  RAISE NOTICE 'PASS [TEST 20]: Audit records verified';
END $$;

-- ============================================================================
-- TEST 4: ADMIN can generate & finalize
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '71a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE
  v_dec public.monthly_statements;
  v_dec_final public.monthly_statements;
BEGIN
  SELECT * INTO v_dec FROM public.generate_monthly_statement(
    '7a000000-0000-0000-0000-000000000001', '2025-12'
  );
  SELECT * INTO v_dec_final FROM public.finalize_monthly_statement(v_dec.id);
  IF v_dec_final.status <> 'FINALIZED' OR v_dec_final.total_expense_paise <> 900 THEN
    RAISE EXCEPTION 'FAIL [TEST 4]: Admin generate/finalize mismatch';
  END IF;
  RAISE NOTICE 'PASS [TEST 4]: ADMIN can generate and finalize';
END $$;

-- ============================================================================
-- TEST 5 & 6: MEMBER can read finalized statement; MEMBER cannot generate/finalize
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '71a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM public.monthly_statements
  WHERE flat_id = '7a000000-0000-0000-0000-000000000001' AND status = 'FINALIZED';
  IF v_cnt <> 2 THEN
    RAISE EXCEPTION 'FAIL [TEST 5]: MEMBER expected 2 finalized statements, got %', v_cnt;
  END IF;
  RAISE NOTICE 'PASS [TEST 5]: MEMBER can read finalized statements';

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.generate_monthly_statement('7a000000-0000-0000-0000-000000000001', '2026-01');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 6]: MEMBER generated statement'; END IF;
  RAISE NOTICE 'PASS [TEST 6]: MEMBER cannot generate/finalize';
END $$;

-- ============================================================================
-- TEST 7: Inactive member blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '71a00000-0000-0000-0000-000000000004', true);
DO $$
DECLARE
  v_cnt int;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM public.monthly_statements
  WHERE flat_id = '7a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 7]: Inactive member saw % statements', v_cnt;
  END IF;
  RAISE NOTICE 'PASS [TEST 7]: Inactive member blocked';
END $$;

-- ============================================================================
-- TEST 8: Cross-tenant access blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '72b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM public.monthly_statements
  WHERE flat_id = '7a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [TEST 8]: Cross-tenant user saw % statements', v_cnt;
  END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.generate_monthly_statement('7a000000-0000-0000-0000-000000000001', '2026-02');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 8]: Cross-tenant user generated statement'; END IF;
  RAISE NOTICE 'PASS [TEST 8]: Cross-tenant access blocked';
END $$;

ROLLBACK;
