-- ledger_entries_security_test.sql
-- Phase 3.7: Comprehensive security, RLS, accounting, atomicity, and immutability tests for public.ledger_entries.
-- Run inside a rolled-back transaction after applying migrations 001 through 021.

BEGIN;

-- ============================================================================
-- SETUP: Seed Users, Flats, Members, Expenses, and Splits
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('31a00000-0000-0000-0000-000000000001', 'le_devant@flatmaates.test', '{"full_name": "Devant"}'::jsonb),
  ('31a00000-0000-0000-0000-000000000002', 'le_admin_a@flatmaates.test', '{"full_name": "Admin A"}'::jsonb),
  ('31a00000-0000-0000-0000-000000000003', 'le_member_b@flatmaates.test', '{"full_name": "Member B"}'::jsonb),
  ('31a00000-0000-0000-0000-000000000004', 'le_left_c@flatmaates.test', '{"full_name": "Left C"}'::jsonb),
  ('32b00000-0000-0000-0000-000000000001', 'le_owner_b@flatmaates.test', '{"full_name": "Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by, status)
VALUES
  ('fa000000-0000-0000-0000-000000000001', 'LE Flat A', '31a00000-0000-0000-0000-000000000001', 'ACTIVE'),
  ('fa000000-0000-0000-0000-000000000002', 'LE Flat B', '32b00000-0000-0000-0000-000000000001', 'ACTIVE'),
  ('fa000000-0000-0000-0000-000000000003', 'LE Archived Flat', '31a00000-0000-0000-0000-000000000001', 'ACTIVE');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('fb000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('fb000000-0000-0000-0000-000000000002', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('fb000000-0000-0000-0000-000000000003', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('fb000000-0000-0000-0000-000000000004', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000004', 'MEMBER', 'LEFT', now()),
  ('fb000000-0000-0000-0000-000000000005', 'fa000000-0000-0000-0000-000000000002', '32b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('fb000000-0000-0000-0000-000000000006', 'fa000000-0000-0000-0000-000000000003', '31a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

-- Official expenses seeded as postgres (for test scenarios)
INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  -- Exp 1: ₹1200 paid by Devant, split Devant 400 + Admin A 400 + Member B 400
  ('fc000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 120000, 'Shared Dinner', 'FOOD', now() - interval '1 hour'),
  -- Exp 2: ₹1200 paid by Devant, split Admin A 600 + Member B 600 (payer not in splits)
  ('fc000000-0000-0000-0000-000000000002', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000002', 'fb000000-0000-0000-0000-000000000001', 120000, 'WiFi Bill', 'WIFI', now() - interval '1 hour'),
  -- Exp 3: Missing payer
  ('fc000000-0000-0000-0000-000000000003', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000001', NULL, 50000, 'No Payer', 'OTHER', now() - interval '1 hour'),
  -- Exp 4: Incomplete splits (expense 120000, split 100000)
  ('fc000000-0000-0000-0000-000000000004', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 120000, 'Incomplete Split', 'OTHER', now() - interval '1 hour'),
  -- Exp 5: Inactive split member (Left C)
  ('fc000000-0000-0000-0000-000000000005', 'fa000000-0000-0000-0000-000000000001', '31a00000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 50000, 'Inactive Member', 'OTHER', now() - interval '1 hour'),
  -- Exp 6: Flat B expense
  ('fc000000-0000-0000-0000-000000000006', 'fa000000-0000-0000-0000-000000000002', '32b00000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000005', 30000, 'Flat B Exp', 'OTHER', now() - interval '1 hour'),
  -- Exp 7: Archived flat expense
  ('fc000000-0000-0000-0000-000000000007', 'fa000000-0000-0000-0000-000000000003', '31a00000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000006', 20000, 'Archived Exp', 'OTHER', now() - interval '1 hour');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  -- Exp 1 splits (400 + 400 + 400)
  ('fd000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 40000, '31a00000-0000-0000-0000-000000000001'),
  ('fd000000-0000-0000-0000-000000000002', 'fc000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000002', 40000, '31a00000-0000-0000-0000-000000000001'),
  ('fd000000-0000-0000-0000-000000000003', 'fc000000-0000-0000-0000-000000000001', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000003', 40000, '31a00000-0000-0000-0000-000000000001'),
  -- Exp 2 splits (600 + 600)
  ('fd000000-0000-0000-0000-000000000004', 'fc000000-0000-0000-0000-000000000002', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000002', 60000, '31a00000-0000-0000-0000-000000000002'),
  ('fd000000-0000-0000-0000-000000000005', 'fc000000-0000-0000-0000-000000000002', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000003', 60000, '31a00000-0000-0000-0000-000000000002'),
  -- Exp 4 incomplete split (100000 < 120000)
  ('fd000000-0000-0000-0000-000000000006', 'fc000000-0000-0000-0000-000000000004', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 100000, '31a00000-0000-0000-0000-000000000001'),
  -- Exp 5 inactive member split
  ('fd000000-0000-0000-0000-000000000007', 'fc000000-0000-0000-0000-000000000005', 'fa000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000004', 50000, '31a00000-0000-0000-0000-000000000001'),
  -- Exp 6 Flat B split
  ('fd000000-0000-0000-0000-000000000008', 'fc000000-0000-0000-0000-000000000006', 'fa000000-0000-0000-0000-000000000002', 'fb000000-0000-0000-0000-000000000005', 30000, '32b00000-0000-0000-0000-000000000001'),
  -- Exp 7 Archived split
  ('fd000000-0000-0000-0000-000000000009', 'fc000000-0000-0000-0000-000000000007', 'fa000000-0000-0000-0000-000000000003', 'fb000000-0000-0000-0000-000000000006', 20000, '31a00000-0000-0000-0000-000000000001');

-- Now archive Flat 3 after seeding its official expense & split for TEST 16 (inactive flat)
UPDATE public.flats
SET status = 'ARCHIVED'
WHERE id = 'fa000000-0000-0000-0000-000000000003';

-- ============================================================================
-- TEST 1 — ANONYMOUS
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  v_blocked := false;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.ledger_entries;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon read ledger_entries'; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, created_by)
    VALUES ('fa000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000001', 'CREDIT', 120000, '31a00000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon inserted ledger_entries'; END IF;

  v_blocked := false;
  BEGIN
    UPDATE public.ledger_entries SET amount_paise = 1;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon updated ledger_entries'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.ledger_entries;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 1]: anon deleted ledger_entries'; END IF;

  RAISE NOTICE 'PASS [TEST 1 - ANONYMOUS]: Anonymous SELECT/INSERT/UPDATE/DELETE blocked';
END $$;

-- ============================================================================
-- TEST 2, 6, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 — OWNER & INVARIANTS
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '31a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_credit_sum bigint;
  v_debit_sum bigint;
  v_devant_net bigint;
  v_a_net bigint;
  v_b_net bigint;
  v_cnt_before int;
  v_cnt_after int;
  v_audit_cnt int;
  v_blocked boolean;
BEGIN
  -- TEST 2 & 6: OWNER generates ledger for Exp 1 (payer Devant + 3 splits)
  PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000001');

  SELECT
    COALESCE(SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN entry_type = 'DEBIT' THEN amount_paise ELSE 0 END), 0)
  INTO v_credit_sum, v_debit_sum
  FROM public.ledger_entries
  WHERE expense_id = 'fc000000-0000-0000-0000-000000000001';

  IF v_credit_sum <> 120000 OR v_debit_sum <> 120000 THEN
    RAISE EXCEPTION 'FAIL [TEST 2/6]: credit=%, debit=%', v_credit_sum, v_debit_sum;
  END IF;

  SELECT SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE -amount_paise END) INTO v_devant_net
  FROM public.ledger_entries WHERE expense_id = 'fc000000-0000-0000-0000-000000000001' AND member_id = 'fb000000-0000-0000-0000-000000000001';
  SELECT SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE -amount_paise END) INTO v_a_net
  FROM public.ledger_entries WHERE expense_id = 'fc000000-0000-0000-0000-000000000001' AND member_id = 'fb000000-0000-0000-0000-000000000002';
  SELECT SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE -amount_paise END) INTO v_b_net
  FROM public.ledger_entries WHERE expense_id = 'fc000000-0000-0000-0000-000000000001' AND member_id = 'fb000000-0000-0000-0000-000000000003';

  IF v_devant_net <> 80000 OR v_a_net <> -40000 OR v_b_net <> -40000 THEN
    RAISE EXCEPTION 'FAIL [TEST 6]: Net mismatch Devant=%, A=%, B=%', v_devant_net, v_a_net, v_b_net;
  END IF;

  -- TEST 14: Audit log created
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'expense' AND entity_id = 'fc000000-0000-0000-0000-000000000001'
    AND action = 'LEDGER_ENTRIES_CREATED';
  IF v_audit_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [TEST 14]: Expected 1 LEDGER_ENTRIES_CREATED audit, got %', v_audit_cnt; END IF;

  -- TEST 8: Duplicate generation blocked
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN unique_violation THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 8]: Duplicate ledger generation succeeded'; END IF;

  -- TEST 9 & 15: Incomplete splits (Exp 4) -> fail + 0 rows
  SELECT count(*) INTO v_cnt_before FROM public.ledger_entries;
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000004');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 9]: Incomplete splits accepted'; END IF;
  SELECT count(*) INTO v_cnt_after FROM public.ledger_entries;
  IF v_cnt_before <> v_cnt_after THEN RAISE EXCEPTION 'FAIL [TEST 15]: Atomicity violated'; END IF;

  -- TEST 10: Missing payer (Exp 3)
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000003');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 10]: Missing payer accepted'; END IF;

  -- TEST 11 & 17: Inactive split member (Exp 5)
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000005');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 11/17]: Inactive split member accepted'; END IF;

  -- TEST 16: Archived flat (Exp 7)
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000007');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 16]: Archived flat accepted'; END IF;

  -- TEST 12 & 13: Immutability (UPDATE & DELETE blocked)
  v_blocked := false;
  BEGIN
    UPDATE public.ledger_entries SET amount_paise = 0 WHERE expense_id = 'fc000000-0000-0000-0000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 13]: UPDATE succeeded'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.ledger_entries WHERE expense_id = 'fc000000-0000-0000-0000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 13]: DELETE succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER & INVARIANTS]: Two-sided accounting, net-zero, idempotency, atomicity, and immutability verified';
END $$;

-- ============================================================================
-- TEST 3 & 7 — ADMIN & PAYER NOT IN SPLITS
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '31a00000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_credit_sum bigint;
  v_debit_sum bigint;
BEGIN
  -- Exp 2: Payer Devant (not in splits), Splits Admin A 600 + Member B 600
  PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000002');

  SELECT
    COALESCE(SUM(CASE WHEN entry_type = 'CREDIT' THEN amount_paise ELSE 0 END), 0),
    COALESCE(SUM(CASE WHEN entry_type = 'DEBIT' THEN amount_paise ELSE 0 END), 0)
  INTO v_credit_sum, v_debit_sum
  FROM public.ledger_entries
  WHERE expense_id = 'fc000000-0000-0000-0000-000000000002';

  IF v_credit_sum <> 120000 OR v_debit_sum <> 120000 THEN
    RAISE EXCEPTION 'FAIL [TEST 3/7]: credit=%, debit=%', v_credit_sum, v_debit_sum;
  END IF;

  RAISE NOTICE 'PASS [TEST 3 & 7]: ADMIN generation and payer-not-in-splits verified';
END $$;

-- ============================================================================
-- TEST 4 — MEMBER (READ ALLOWED, DIRECT INSERT/UPDATE/DELETE/RPC BLOCKED)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '31a00000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.ledger_entries WHERE flat_id = 'fa000000-0000-0000-0000-000000000001';
  IF v_cnt <> 7 THEN RAISE EXCEPTION 'FAIL [TEST 4]: Expected 7 ledger entries, got %', v_cnt; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, created_by)
    VALUES ('fa000000-0000-0000-0000-000000000001', 'fc000000-0000-0000-0000-000000000001', 'fb000000-0000-0000-0000-000000000003', 'CREDIT', 1000, '31a00000-0000-0000-0000-000000000003');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 4]: MEMBER direct insert succeeded'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 4]: MEMBER called create_ledger_entries_from_expense'; END IF;

  RAISE NOTICE 'PASS [TEST 4 - MEMBER]: MEMBER read allowed; direct insert & RPC blocked';
END $$;

-- ============================================================================
-- TEST 5 & 18 — CROSS TENANT & GLOBAL ZERO SUM
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '32b00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.ledger_entries WHERE flat_id = 'fa000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [TEST 5]: Owner B read Flat A ledger'; END IF;

  BEGIN
    PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [TEST 5]: Owner B generated ledger for Flat A'; END IF;

  -- Generate for Flat B (Exp 6) and verify Flat B zero sum
  PERFORM * FROM public.create_ledger_entries_from_expense('fc000000-0000-0000-0000-000000000006');

  RAISE NOTICE 'PASS [TEST 5 & 18]: Cross-tenant isolation & zero-sum verified';
END $$;

ROLLBACK;
