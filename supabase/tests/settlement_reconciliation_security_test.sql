-- settlement_reconciliation_security_test.sql
-- Phase 4.3: Security, RLS, reconciliation math, lifecycle, and immutability tests for public.member_outstanding_balances.
-- Run inside a rolled-back transaction after applying migrations 001 through 024.

BEGIN;

-- ============================================================================
-- SETUP: Seed Users, Flats, Members, Expenses, Splits, Ledger
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('61a00000-0000-0000-0000-000000000001', 'sr_owner_b@flatmaates.test', '{"full_name": "SR Owner B"}'::jsonb),
  ('61a00000-0000-0000-0000-000000000002', 'sr_admin_c@flatmaates.test', '{"full_name": "SR Admin C"}'::jsonb),
  ('61a00000-0000-0000-0000-000000000003', 'sr_member_a@flatmaates.test', '{"full_name": "SR Member A"}'::jsonb),
  ('62b00000-0000-0000-0000-000000000001', 'sr_flatb_owner@flatmaates.test', '{"full_name": "SR Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('6a000000-0000-0000-0000-000000000001', 'SR Flat A', '61a00000-0000-0000-0000-000000000001'),
  ('6a000000-0000-0000-0000-000000000002', 'SR Flat B', '62b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('6b000000-0000-0000-0000-000000000001', '6a000000-0000-0000-0000-000000000001', '61a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('6b000000-0000-0000-0000-000000000002', '6a000000-0000-0000-0000-000000000001', '61a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('6b000000-0000-0000-0000-000000000003', '6a000000-0000-0000-0000-000000000001', '61a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('6b000000-0000-0000-0000-000000000004', '6a000000-0000-0000-0000-000000000002', '62b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE');

-- Expense 1000 paise paid by Owner B (member 1); split 100% to Member A (member 3) -> A = -1000, B = +1000
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES ('6c000000-0000-0000-0000-000000000001', '6a000000-0000-0000-0000-000000000001', '61a00000-0000-0000-0000-000000000001', '6b000000-0000-0000-0000-000000000001', 1000, 'Utility', 'ELECTRICITY', now() - interval '1 hour');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES ('6d000000-0000-0000-0000-000000000001', '6c000000-0000-0000-0000-000000000001', '6a000000-0000-0000-0000-000000000001', '6b000000-0000-0000-0000-000000000003', 1000, '61a00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('6a000000-0000-0000-0000-000000000001', '6c000000-0000-0000-0000-000000000001', '6b000000-0000-0000-0000-000000000001', 'CREDIT', 1000, NULL, '61a00000-0000-0000-0000-000000000001'),
  ('6a000000-0000-0000-0000-000000000001', '6c000000-0000-0000-0000-000000000001', '6b000000-0000-0000-0000-000000000003', 'DEBIT', 1000, '6d000000-0000-0000-0000-000000000001', '61a00000-0000-0000-0000-000000000001');

-- ============================================================================
-- ANONYMOUS BLOCKED
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon read member_outstanding_balances'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'INSERT INTO public.member_outstanding_balances (flat_id, member_id) VALUES (''6a000000-0000-0000-0000-000000000001'', ''6b000000-0000-0000-0000-000000000001'')';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon inserted into view'; END IF;

  RAISE NOTICE 'PASS [ANON_RECONCILIATION]: Anonymous access blocked';
END $$;

-- ============================================================================
-- OWNER: LIFECYCLE (PENDING -> COMPLETED, CANCELLED), ZERO-SUM, READ-ONLY VIEW
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '61a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_s1 public.settlements;
  v_s_cancel public.settlements;
  v_a_out bigint;
  v_b_out bigint;
  v_flat_sum bigint;
  v_paid_sum bigint;
  v_recv_sum bigint;
  v_blocked boolean;
BEGIN
  -- Create PENDING settlement A -> B = 600: should NOT change outstanding balance yet
  SELECT * INTO v_s1 FROM public.create_settlement(
    '6a000000-0000-0000-0000-000000000001',
    '6b000000-0000-0000-0000-000000000003',
    '6b000000-0000-0000-0000-000000000001',
    600
  );

  SELECT outstanding_balance_paise INTO v_a_out FROM public.member_outstanding_balances
  WHERE member_id = '6b000000-0000-0000-0000-000000000003';
  SELECT outstanding_balance_paise INTO v_b_out FROM public.member_outstanding_balances
  WHERE member_id = '6b000000-0000-0000-0000-000000000001';
  IF v_a_out <> -1000 OR v_b_out <> 1000 THEN
    RAISE EXCEPTION 'FAIL [PENDING]: Expected A=-1000, B=1000, got A=%, B=%', v_a_out, v_b_out;
  END IF;

  -- Complete settlement A -> B = 600: A = -400, B = +400
  PERFORM * FROM public.complete_settlement(v_s1.id, 'UPI', 'UTR-REC-1');

  -- Also create & cancel another settlement A -> B = 200: must contribute 0
  SELECT * INTO v_s_cancel FROM public.create_settlement(
    '6a000000-0000-0000-0000-000000000001',
    '6b000000-0000-0000-0000-000000000003',
    '6b000000-0000-0000-0000-000000000001',
    200
  );
  PERFORM * FROM public.cancel_settlement(v_s_cancel.id);

  SELECT outstanding_balance_paise INTO v_a_out FROM public.member_outstanding_balances
  WHERE member_id = '6b000000-0000-0000-0000-000000000003';
  SELECT outstanding_balance_paise INTO v_b_out FROM public.member_outstanding_balances
  WHERE member_id = '6b000000-0000-0000-0000-000000000001';
  IF v_a_out <> -400 OR v_b_out <> 400 THEN
    RAISE EXCEPTION 'FAIL [COMPLETED]: Expected A=-400, B=400, got A=%, B=%', v_a_out, v_b_out;
  END IF;

  -- Zero-sum & settlement symmetry invariant
  SELECT SUM(outstanding_balance_paise), SUM(settlement_paid_paise), SUM(settlement_received_paise)
  INTO v_flat_sum, v_paid_sum, v_recv_sum
  FROM public.member_outstanding_balances
  WHERE flat_id = '6a000000-0000-0000-0000-000000000001';
  IF v_flat_sum <> 0 OR v_paid_sum <> 600 OR v_recv_sum <> 600 THEN
    RAISE EXCEPTION 'FAIL [INVARIANT]: sum=%, paid=%, recv=%', v_flat_sum, v_paid_sum, v_recv_sum;
  END IF;

  -- Read-only view checks (INSERT/UPDATE/DELETE rejected)
  v_blocked := false;
  BEGIN
    EXECUTE 'INSERT INTO public.member_outstanding_balances (flat_id, member_id) VALUES (''6a000000-0000-0000-0000-000000000001'', ''6b000000-0000-0000-0000-000000000001'')';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: INSERT succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'UPDATE public.member_outstanding_balances SET outstanding_balance_paise = 0';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: UPDATE succeeded'; END IF;

  v_blocked := false;
  BEGIN
    EXECUTE 'DELETE FROM public.member_outstanding_balances';
  EXCEPTION WHEN insufficient_privilege OR object_not_in_prerequisite_state THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [READ_ONLY]: DELETE succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER_RECONCILIATION]: Lifecycle, reconciliation math, zero-sum, and read-only view verified';
END $$;

-- ============================================================================
-- ADMIN, MEMBER, AND CROSS-TENANT
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '61a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances WHERE flat_id = '6a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 3 THEN RAISE EXCEPTION 'FAIL [ADMIN]: Expected 3 rows, got %', v_cnt; END IF;
  RAISE NOTICE 'PASS [ADMIN_RECONCILIATION]: ADMIN read verified';
END $$;

SELECT set_config('request.jwt.claim.sub', '61a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances WHERE flat_id = '6a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 3 THEN RAISE EXCEPTION 'FAIL [MEMBER]: Expected 3 rows, got %', v_cnt; END IF;
  RAISE NOTICE 'PASS [MEMBER_RECONCILIATION]: MEMBER read verified';
END $$;

SELECT set_config('request.jwt.claim.sub', '62b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances WHERE flat_id = '6a000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]: Owner B read Flat A outstanding balances'; END IF;
  RAISE NOTICE 'PASS [CROSS_TENANT_RECONCILIATION]: Cross-tenant read blocked';
END $$;

ROLLBACK;
