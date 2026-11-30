-- expense_splits_security_test.sql
-- Phase 3.6: Security, RLS, privilege, sum-invariant, atomicity, and audit test suite for public.expense_splits.
-- Run inside a rolled-back transaction after applying migrations 001 through 020.

BEGIN;

-- ============================================================================
-- SETUP: Seed Auth Users, Flats, Memberships, and Official Expenses
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('21a00000-0000-0000-0000-000000000001', 'es_owner_a@flatmaates.test', '{"full_name": "ES Owner A"}'::jsonb),
  ('21a00000-0000-0000-0000-000000000002', 'es_admin_a@flatmaates.test', '{"full_name": "ES Admin A"}'::jsonb),
  ('21a00000-0000-0000-0000-000000000003', 'es_member_a@flatmaates.test', '{"full_name": "ES Member A"}'::jsonb),
  ('22b00000-0000-0000-0000-000000000002', 'es_owner_b@flatmaates.test', '{"full_name": "ES Owner B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('ea000000-0000-0000-0000-000000000001', 'ES Flat A', '21a00000-0000-0000-0000-000000000001'),
  ('ea000000-0000-0000-0000-000000000002', 'ES Flat B', '22b00000-0000-0000-0000-000000000002');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status)
VALUES
  ('eb000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', '21a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE'),
  ('eb000000-0000-0000-0000-000000000002', 'ea000000-0000-0000-0000-000000000001', '21a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE'),
  ('eb000000-0000-0000-0000-000000000003', 'ea000000-0000-0000-0000-000000000001', '21a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE'),
  ('eb000000-0000-0000-0000-000000000004', 'ea000000-0000-0000-0000-000000000002', '22b00000-0000-0000-0000-000000000002', 'OWNER', 'ACTIVE');

INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('ec000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', '21a00000-0000-0000-0000-000000000001', 'eb000000-0000-0000-0000-000000000001', 120000, 'Groceries 1200', 'GROCERIES', now() - interval '1 hour'),
  ('ec000000-0000-0000-0000-000000000002', 'ea000000-0000-0000-0000-000000000001', '21a00000-0000-0000-0000-000000000002', 'eb000000-0000-0000-0000-000000000002', 90000, 'WiFi 900', 'WIFI', now() - interval '1 hour'),
  ('ec000000-0000-0000-0000-000000000003', 'ea000000-0000-0000-0000-000000000002', '22b00000-0000-0000-0000-000000000002', 'eb000000-0000-0000-0000-000000000004', 50000, 'Flat B Expense', 'OTHER', now() - interval '1 hour');

-- ============================================================================
-- [ANON_SPLITS] Anonymous SELECT/INSERT/UPDATE/DELETE blocked
-- ============================================================================
SET LOCAL ROLE anon;

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean;
BEGIN
  v_blocked := false;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.expense_splits;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_SPLITS]: anon read rows'; END IF;

  v_blocked := false;
  BEGIN
    INSERT INTO public.expense_splits (expense_id, flat_id, member_id, amount_paise, created_by)
    VALUES ('ec000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', 'eb000000-0000-0000-0000-000000000001', 120000, '21a00000-0000-0000-0000-000000000001');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_SPLITS]: anon inserted split'; END IF;

  v_blocked := false;
  BEGIN
    UPDATE public.expense_splits SET amount_paise = 1;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_SPLITS]: anon updated split'; END IF;

  v_blocked := false;
  BEGIN
    DELETE FROM public.expense_splits;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_SPLITS]: anon deleted split'; END IF;

  RAISE NOTICE 'PASS [ANON_SPLITS]: Anonymous SELECT/INSERT/UPDATE/DELETE blocked';
END $$;

-- ============================================================================
-- [SUM_VALIDATION], [SUM_VALIDATION_OVER], [DUPLICATE_MEMBER], [INVALID_MEMBER],
-- [INVALID_EXPENSE], [LIFECYCLE], [ATOMICITY], [EXACT_TOTAL], [OWNER_SPLITS], [AUDIT],
-- [IMMUTABILITY], [DELETE_ATTACK]
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '21a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_blocked boolean;
  v_cnt int;
  v_audit_cnt int;
BEGIN
  -- [SUM_VALIDATION]: Under-allocation (40000 + 40000 != 120000)
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      'ec000000-0000-0000-0000-000000000001',
      '[
        {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 40000},
        {"member_id": "eb000000-0000-0000-0000-000000000002", "amount_paise": 40000}
      ]'::jsonb
    );
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [SUM_VALIDATION]: Under-allocation accepted'; END IF;

  -- [SUM_VALIDATION_OVER]: Over-allocation (40000 + 40000 + 50000 != 120000)
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      'ec000000-0000-0000-0000-000000000001',
      '[
        {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 40000},
        {"member_id": "eb000000-0000-0000-0000-000000000002", "amount_paise": 40000},
        {"member_id": "eb000000-0000-0000-0000-000000000003", "amount_paise": 50000}
      ]'::jsonb
    );
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [SUM_VALIDATION_OVER]: Over-allocation accepted'; END IF;

  -- [DUPLICATE_MEMBER]: Same member twice
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      'ec000000-0000-0000-0000-000000000001',
      '[
        {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 60000},
        {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 60000}
      ]'::jsonb
    );
  EXCEPTION WHEN unique_violation THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DUPLICATE_MEMBER]: Duplicate member accepted'; END IF;

  -- [INVALID_MEMBER] & [ATOMICITY]: Member from Flat B rejected; 0 partial rows committed
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      'ec000000-0000-0000-0000-000000000001',
      '[
        {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 60000},
        {"member_id": "eb000000-0000-0000-0000-000000000004", "amount_paise": 60000}
      ]'::jsonb
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID_MEMBER]: Cross-flat member accepted'; END IF;

  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE expense_id = 'ec000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [ATOMICITY]: Partial split rows committed (%)', v_cnt; END IF;

  -- [INVALID_EXPENSE]: Expense from Flat B rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      'ec000000-0000-0000-0000-000000000003',
      '[{"member_id": "eb000000-0000-0000-0000-000000000004", "amount_paise": 50000}]'::jsonb
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID_EXPENSE]: Cross-flat expense accepted'; END IF;

  -- [LIFECYCLE]: Nonexistent official expense rejected
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.create_expense_splits(
      '99999999-9999-9999-9999-999999999999',
      '[{"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 120000}]'::jsonb
    );
  EXCEPTION WHEN no_data_found THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [LIFECYCLE]: Nonexistent expense accepted'; END IF;

  -- [EXACT_TOTAL] & [OWNER_SPLITS]: 120000 = 40000 + 40000 + 40000
  PERFORM * FROM public.create_expense_splits(
    'ec000000-0000-0000-0000-000000000001',
    '[
      {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 40000},
      {"member_id": "eb000000-0000-0000-0000-000000000002", "amount_paise": 40000},
      {"member_id": "eb000000-0000-0000-0000-000000000003", "amount_paise": 40000}
    ]'::jsonb
  );

  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE expense_id = 'ec000000-0000-0000-0000-000000000001';
  IF v_cnt <> 3 THEN RAISE EXCEPTION 'FAIL [OWNER_SPLITS]: Expected 3 split rows, got %', v_cnt; END IF;

  -- [AUDIT]: EXPENSE_SPLITS_CREATED logged
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'expense'
    AND entity_id = 'ec000000-0000-0000-0000-000000000001'
    AND action = 'EXPENSE_SPLITS_CREATED';
  IF v_audit_cnt <> 1 THEN RAISE EXCEPTION 'FAIL [AUDIT]: Expected 1 EXPENSE_SPLITS_CREATED log, got %', v_audit_cnt; END IF;

  -- [IMMUTABILITY]: Direct UPDATE blocked
  v_blocked := false;
  BEGIN
    UPDATE public.expense_splits SET amount_paise = 1 WHERE expense_id = 'ec000000-0000-0000-0000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: UPDATE on expense_splits succeeded'; END IF;

  -- [DELETE_ATTACK]: Direct DELETE blocked
  v_blocked := false;
  BEGIN
    DELETE FROM public.expense_splits WHERE expense_id = 'ec000000-0000-0000-0000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DELETE_ATTACK]: DELETE on expense_splits succeeded'; END IF;

  RAISE NOTICE 'PASS [OWNER_SPLITS]: Sum validation, atomicity, duplicate/member/expense checks, audit, immutability, and DELETE block verified';
END $$;

-- ============================================================================
-- [ADMIN_SPLITS] ADMIN authorized creation
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '21a00000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_cnt int;
BEGIN
  PERFORM * FROM public.create_expense_splits(
    'ec000000-0000-0000-0000-000000000002',
    '[
      {"member_id": "eb000000-0000-0000-0000-000000000001", "amount_paise": 30000},
      {"member_id": "eb000000-0000-0000-0000-000000000002", "amount_paise": 30000},
      {"member_id": "eb000000-0000-0000-0000-000000000003", "amount_paise": 30000}
    ]'::jsonb
  );
  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE expense_id = 'ec000000-0000-0000-0000-000000000002';
  IF v_cnt <> 3 THEN RAISE EXCEPTION 'FAIL [ADMIN_SPLITS]: Expected 3 splits, got %', v_cnt; END IF;

  RAISE NOTICE 'PASS [ADMIN_SPLITS]: ADMIN split creation verified';
END $$;

-- ============================================================================
-- [MEMBER_SPLITS] MEMBER can read own-flat splits, cannot create splits
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '21a00000-0000-0000-0000-000000000003', true);

DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 6 THEN RAISE EXCEPTION 'FAIL [MEMBER_SPLITS]: Expected 6 splits, got %', v_cnt; END IF;

  BEGIN
    INSERT INTO public.expense_splits (expense_id, flat_id, member_id, amount_paise, created_by)
    VALUES ('ec000000-0000-0000-0000-000000000001', 'ea000000-0000-0000-0000-000000000001', 'eb000000-0000-0000-0000-000000000003', 1000, '21a00000-0000-0000-0000-000000000003');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [MEMBER_SPLITS]: MEMBER inserted split directly'; END IF;

  RAISE NOTICE 'PASS [MEMBER_SPLITS]: MEMBER read allowed; direct insert denied';
END $$;

-- ============================================================================
-- [CROSS_TENANT_SPLITS] Cross-tenant SELECT blocked
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '22b00000-0000-0000-0000-000000000002', true);

DO $$
DECLARE
  v_cnt int;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.expense_splits WHERE flat_id = 'ea000000-0000-0000-0000-000000000001';
  IF v_cnt <> 0 THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT_SPLITS]: Owner B read Flat A splits'; END IF;

  RAISE NOTICE 'PASS [CROSS_TENANT_SPLITS]: Cross-tenant SELECT blocked';
END $$;

ROLLBACK;
