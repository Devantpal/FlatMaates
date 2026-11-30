-- automated_monthly_closing_security_test.sql
-- Phase 5.5: Security, authorization, idempotency, financial integrity,
-- reconciliation failure isolation, audit, and half-open UTC boundary tests.
-- Run inside a rolled-back transaction after applying migrations 001 through 028.

BEGIN;

-- ============================================================================
-- SETUP: 3 Flats (Flat A normal, Flat B broken ledger for failure isolation, Flat C normal)
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('a1a00000-0000-0000-0000-000000000001', 'mc_owner@flatmaates.test', '{"full_name": "MC Owner"}'::jsonb),
  ('a1a00000-0000-0000-0000-000000000002', 'mc_admin@flatmaates.test', '{"full_name": "MC Admin"}'::jsonb),
  ('a1a00000-0000-0000-0000-000000000003', 'mc_member@flatmaates.test', '{"full_name": "MC Member"}'::jsonb),
  ('a1a00000-0000-0000-0000-000000000004', 'mc_inactive@flatmaates.test', '{"full_name": "MC Inactive"}'::jsonb),
  ('a2b00000-0000-0000-0000-000000000001', 'mc_flatb_owner@flatmaates.test', '{"full_name": "MC Flat B Owner"}'::jsonb),
  ('a3c00000-0000-0000-0000-000000000001', 'mc_flatc_owner@flatmaates.test', '{"full_name": "MC Flat C Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('aa000000-0000-0000-0000-000000000001', 'MC Flat A', 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000002', 'MC Flat B', 'a2b00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000003', 'MC Flat C', 'a3c00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('ab000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000004', 'MEMBER', 'LEFT', now()),
  ('ab000000-0000-0000-0000-000000000005', 'aa000000-0000-0000-0000-000000000002', 'a2b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('ab000000-0000-0000-0000-000000000006', 'aa000000-0000-0000-0000-000000000003', 'a3c00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- Flat A Expenses for 2025-11:
-- 27) Expense exactly at period_start_at (2025-11-01 00:00:00+00) -> INCLUDED (1000)
-- 28) Expense exactly at period_end_at (2025-12-01 00:00:00+00) -> EXCLUDED (500)
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('ac000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000001', 1000, 'Start Boundary', 'RENT', '2025-11-01 00:00:00+00'),
  ('ac000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000001', 500, 'End Boundary', 'WIFI', '2025-12-01 00:00:00+00'),
  -- Flat B expense WITHOUT ledger entries (causes reconciliation failure for Flat B)
  ('ac000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000002', 'a2b00000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000005', 2000, 'Broken Flat B', 'OTHER', '2025-11-10 10:00:00+00'),
  -- Flat C valid expense
  ('ac000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000003', 'a3c00000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000006', 800, 'Flat C Power', 'ELECTRICITY', '2025-11-12 10:00:00+00');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('ad000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 1000, 'a1a00000-0000-0000-0000-000000000001'),
  ('ad000000-0000-0000-0000-000000000002', 'ac000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 500, 'a1a00000-0000-0000-0000-000000000001'),
  ('ad000000-0000-0000-0000-000000000003', 'ac000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000006', 800, 'a3c00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000001', 'CREDIT', 1000, NULL, 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'DEBIT', 1000, 'ad000000-0000-0000-0000-000000000001', 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000002', 'ab000000-0000-0000-0000-000000000001', 'CREDIT', 500, NULL, 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000002', 'ab000000-0000-0000-0000-000000000003', 'DEBIT', 500, 'ad000000-0000-0000-0000-000000000002', 'a1a00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000003', 'ac000000-0000-0000-0000-000000000004', 'ab000000-0000-0000-0000-000000000006', 'CREDIT', 800, NULL, 'a3c00000-0000-0000-0000-000000000001'),
  ('aa000000-0000-0000-0000-000000000003', 'ac000000-0000-0000-0000-000000000004', 'ab000000-0000-0000-0000-000000000006', 'DEBIT', 800, 'ad000000-0000-0000-0000-000000000003', 'a3c00000-0000-0000-0000-000000000001');

-- Settlements in Flat A:
-- 29) Completed settlement before period_end_at (2025-11-30 23:59:59+00) -> INCLUDED (300)
-- 30) Completed settlement at period_end_at (2025-12-01 00:00:00+00) -> EXCLUDED (200)
-- 15/16) Pending & Cancelled settlements -> EXCLUDED from closing reconciliation
INSERT INTO public.settlements (id, flat_id, from_member_id, to_member_id, amount_paise, status, payment_method, initiated_at, confirmed_at, created_by)
VALUES
  ('ae000000-0000-0000-0000-000000000001', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000001', 300, 'COMPLETED', 'UPI', '2025-11-29 10:00:00+00', '2025-11-30 23:59:59+00', 'a1a00000-0000-0000-0000-000000000003'),
  ('ae000000-0000-0000-0000-000000000002', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000001', 200, 'COMPLETED', 'UPI', '2025-11-30 23:00:00+00', '2025-12-01 00:00:00+00', 'a1a00000-0000-0000-0000-000000000003'),
  ('ae000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000001', 150, 'PENDING', 'UPI', '2025-11-25 10:00:00+00', NULL, 'a1a00000-0000-0000-0000-000000000003'),
  ('ae000000-0000-0000-0000-000000000004', 'aa000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000001', 100, 'CANCELLED', 'CASH', '2025-11-26 10:00:00+00', NULL, 'a1a00000-0000-0000-0000-000000000003');

-- ============================================================================
-- 1. ANON blocked
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [1]: anon closed flat'; END IF;
  RAISE NOTICE 'PASS [1]: ANON blocked';
END $$;

-- ============================================================================
-- 2, 5, 6. MEMBER, CROSS-TENANT, INACTIVE blocked
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'a1a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [2]: MEMBER closed flat'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.run_automated_monthly_closing('2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [2]: authenticated called batch closing'; END IF;
  RAISE NOTICE 'PASS [2]: MEMBER and client batch call blocked';
END $$;

SELECT set_config('request.jwt.claim.sub', 'a1a00000-0000-0000-0000-000000000004', true);
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [6]: INACTIVE closed flat'; END IF;
  RAISE NOTICE 'PASS [6]: INACTIVE blocked';
END $$;

SELECT set_config('request.jwt.claim.sub', 'a2b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM * FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [5/26]: Cross-tenant closed Flat A'; END IF;
  RAISE NOTICE 'PASS [5/26]: Cross-tenant blocked';
END $$;

-- ============================================================================
-- 3, 7-20, 27-30. OWNER closes Flat A, Idempotency, Financial Integrity, Boundaries
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'a1a00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_r1 public.monthly_closing_runs;
  v_r2 public.monthly_closing_runs;
  v_stmt public.monthly_statements;
  v_mem_a_out bigint;
  v_mem_b_out bigint;
  v_blocked boolean := false;
BEGIN
  -- Open/future month cannot be closed prematurely
  BEGIN
    PERFORM * FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2099-01');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ELIGIBILITY]: Future month allowed'; END IF;

  -- First execution -> FINALIZED
  SELECT * INTO v_r1 FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  IF v_r1.status <> 'FINALIZED' OR v_r1.statement_id IS NULL THEN
    RAISE EXCEPTION 'FAIL [3/7]: Expected FINALIZED, got %', v_r1.status;
  END IF;

  -- Second execution -> Idempotent (same statement_id, no duplicates)
  SELECT * INTO v_r2 FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-11');
  IF v_r2.statement_id <> v_r1.statement_id THEN
    RAISE EXCEPTION 'FAIL [8]: Duplicate statement created';
  END IF;
  IF (SELECT count(*) FROM public.monthly_statements WHERE flat_id = 'aa000000-0000-0000-0000-000000000001' AND billing_month = '2025-11') <> 1 THEN
    RAISE EXCEPTION 'FAIL [8]: >1 statement rows';
  END IF;
  IF (SELECT count(*) FROM public.monthly_statement_categories WHERE statement_id = v_r1.statement_id) <> 1 THEN
    RAISE EXCEPTION 'FAIL [9]: Duplicate category snapshots';
  END IF;
  IF (SELECT count(*) FROM public.monthly_statement_members WHERE statement_id = v_r1.statement_id) <> 3 THEN
    RAISE EXCEPTION 'FAIL [10]: Duplicate member snapshots';
  END IF;

  -- Boundaries & reconciliation:
  -- 1000 expense included, 500 at end excluded; 300 completed settlement included, 200 at end excluded; pending/cancelled excluded
  SELECT * INTO v_stmt FROM public.monthly_statements WHERE id = v_r1.statement_id;
  IF v_stmt.total_expense_paise <> 1000 OR v_stmt.total_completed_settlement_paise <> 300 OR v_stmt.closing_net_balance_paise <> 0 THEN
    RAISE EXCEPTION 'FAIL [11-17/27-30]: exp=%, settle=%, net=%',
      v_stmt.total_expense_paise, v_stmt.total_completed_settlement_paise, v_stmt.closing_net_balance_paise;
  END IF;

  SELECT closing_outstanding_paise INTO v_mem_a_out
  FROM public.monthly_statement_members WHERE statement_id = v_r1.statement_id AND member_id = 'ab000000-0000-0000-0000-000000000003';
  SELECT closing_outstanding_paise INTO v_mem_b_out
  FROM public.monthly_statement_members WHERE statement_id = v_r1.statement_id AND member_id = 'ab000000-0000-0000-0000-000000000001';
  IF v_mem_a_out <> -700 OR v_mem_b_out <> 700 THEN
    RAISE EXCEPTION 'FAIL [13]: Expected A=-700, B=700, got A=%, B=%', v_mem_a_out, v_mem_b_out;
  END IF;

  RAISE NOTICE 'PASS [3/7-20/27-30]: OWNER close, idempotency, integrity, boundaries verified';
END $$;

-- ============================================================================
-- 4. ADMIN can trigger closing (2025-12 for Flat A)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', 'a1a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE v_r public.monthly_closing_runs;
BEGIN
  SELECT * INTO v_r FROM public.close_flat_month('aa000000-0000-0000-0000-000000000001', '2025-12');
  IF v_r.status <> 'FINALIZED' THEN RAISE EXCEPTION 'FAIL [4]: ADMIN close failed'; END IF;
  RAISE NOTICE 'PASS [4]: ADMIN close verified';
END $$;

-- ============================================================================
-- 19, 21-25. FAILURE ISOLATION & RETRY & AUDIT (Flat B fails; Flat C succeeds)
-- ============================================================================
RESET ROLE;
DO $$
DECLARE
  v_b public.monthly_closing_runs;
  v_c public.monthly_closing_runs;
  v_b_retry public.monthly_closing_runs;
BEGIN
  -- Run automated batch for 2025-11 across active flats
  PERFORM * FROM public.run_automated_monthly_closing('2025-11');

  SELECT * INTO v_b FROM public.monthly_closing_runs WHERE flat_id = 'aa000000-0000-0000-0000-000000000002' AND billing_month = '2025-11';
  SELECT * INTO v_c FROM public.monthly_closing_runs WHERE flat_id = 'aa000000-0000-0000-0000-000000000003' AND billing_month = '2025-11';

  IF v_b.status <> 'FAILED' THEN RAISE EXCEPTION 'FAIL [19/25]: Flat B should have FAILED, got %', v_b.status; END IF;
  IF v_c.status <> 'FINALIZED' THEN RAISE EXCEPTION 'FAIL [25]: Flat C should have FINALIZED, got %', v_c.status; END IF;
  IF EXISTS (SELECT 1 FROM public.monthly_statements WHERE flat_id = 'aa000000-0000-0000-0000-000000000002' AND status = 'FINALIZED') THEN
    RAISE EXCEPTION 'FAIL [19]: Broken Flat B must not be finalized';
  END IF;

  -- Fix Flat B ledger, then retry closing -> succeeds
  INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
  VALUES ('ad000000-0000-0000-0000-000000000004', 'ac000000-0000-0000-0000-000000000003', 'aa000000-0000-0000-0000-000000000002', 'ab000000-0000-0000-0000-000000000005', 2000, 'a2b00000-0000-0000-0000-000000000001');
  INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
  VALUES
    ('aa000000-0000-0000-0000-000000000002', 'ac000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000005', 'CREDIT', 2000, NULL, 'a2b00000-0000-0000-0000-000000000001'),
    ('aa000000-0000-0000-0000-000000000002', 'ac000000-0000-0000-0000-000000000003', 'ab000000-0000-0000-0000-000000000005', 'DEBIT', 2000, 'ad000000-0000-0000-0000-000000000004', 'a2b00000-0000-0000-0000-000000000001');

  SELECT * INTO v_b_retry FROM public._close_flat_month_internal(
    'aa000000-0000-0000-0000-000000000002', '2025-11', 'a2b00000-0000-0000-0000-000000000001', 'MANUAL', interval '0 seconds'
  );
  IF v_b_retry.status <> 'FINALIZED' OR v_b_retry.attempt_count < 2 THEN
    RAISE EXCEPTION 'FAIL [24]: Flat B retry failed';
  END IF;

  -- Verify audit events
  IF (SELECT count(*) FROM public.audit_logs WHERE action = 'MONTHLY_CLOSING_STARTED') < 3
     OR (SELECT count(*) FROM public.audit_logs WHERE action = 'MONTHLY_CLOSING_FINALIZED') < 3
     OR (SELECT count(*) FROM public.audit_logs WHERE action = 'MONTHLY_CLOSING_FAILED') < 1
     OR (SELECT count(*) FROM public.audit_logs WHERE action = 'MONTHLY_CLOSING_SKIPPED') < 1 THEN
    RAISE EXCEPTION 'FAIL [21-24]: Missing closing audit events';
  END IF;

  RAISE NOTICE 'PASS [19/21-25]: Failure isolation, retry, and audit logs verified';
END $$;

ROLLBACK;
