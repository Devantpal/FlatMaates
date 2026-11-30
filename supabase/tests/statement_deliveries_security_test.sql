-- statement_deliveries_security_test.sql
-- Phase 5.3: Security, RLS, lifecycle, immutability, retry, audit, and
-- no-financial-mutation tests for public.statement_deliveries.
-- Run inside a rolled-back transaction after applying migrations 001 through 026.

BEGIN;

-- ============================================================================
-- SETUP: Users, Flats, Members, Expenses, Splits, Ledger, Finalized + Draft Statements
-- ============================================================================
INSERT INTO auth.users (id, email, raw_user_meta_data)
VALUES
  ('81a00000-0000-0000-0000-000000000001', 'sd_owner@flatmaates.test', '{"full_name": "SD Owner"}'::jsonb),
  ('81a00000-0000-0000-0000-000000000002', 'sd_admin@flatmaates.test', '{"full_name": "SD Admin"}'::jsonb),
  ('81a00000-0000-0000-0000-000000000003', 'sd_member@flatmaates.test', '{"full_name": "SD Member"}'::jsonb),
  ('82b00000-0000-0000-0000-000000000001', 'sd_flatb_owner@flatmaates.test', '{"full_name": "SD Flat B Owner"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('8a000000-0000-0000-0000-000000000001', 'SD Flat A', '81a00000-0000-0000-0000-000000000001'),
  ('8a000000-0000-0000-0000-000000000002', 'SD Flat B', '82b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('8b000000-0000-0000-0000-000000000001', '8a000000-0000-0000-0000-000000000001', '81a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('8b000000-0000-0000-0000-000000000002', '8a000000-0000-0000-0000-000000000001', '81a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('8b000000-0000-0000-0000-000000000003', '8a000000-0000-0000-0000-000000000001', '81a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('8b000000-0000-0000-0000-000000000004', '8a000000-0000-0000-0000-000000000002', '82b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('8c000000-0000-0000-0000-000000000001', '8a000000-0000-0000-0000-000000000001', '81a00000-0000-0000-0000-000000000001', '8b000000-0000-0000-0000-000000000001', 1000, 'Nov Power', 'ELECTRICITY', '2025-11-15 10:00:00+00');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('8d000000-0000-0000-0000-000000000001', '8c000000-0000-0000-0000-000000000001', '8a000000-0000-0000-0000-000000000001', '8b000000-0000-0000-0000-000000000003', 1000, '81a00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('8a000000-0000-0000-0000-000000000001', '8c000000-0000-0000-0000-000000000001', '8b000000-0000-0000-0000-000000000001', 'CREDIT', 1000, NULL, '81a00000-0000-0000-0000-000000000001'),
  ('8a000000-0000-0000-0000-000000000001', '8c000000-0000-0000-0000-000000000001', '8b000000-0000-0000-0000-000000000003', 'DEBIT', 1000, '8d000000-0000-0000-0000-000000000001', '81a00000-0000-0000-0000-000000000001');

-- Generate + Finalize 2025-11 and leave 2025-12 as DRAFT
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '81a00000-0000-0000-0000-000000000001', true);

SELECT set_config('app.test_final_stmt_id', (
  SELECT id::text FROM public.finalize_monthly_statement(
    (SELECT id FROM public.generate_monthly_statement('8a000000-0000-0000-0000-000000000001', '2025-11'))
  )
), true);

SELECT set_config('app.test_draft_stmt_id', (
  SELECT id::text FROM public.generate_monthly_statement('8a000000-0000-0000-0000-000000000001', '2025-12')
), true);

-- ============================================================================
-- ANON_DELIVERIES
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.statement_deliveries;
    IF v_cnt = 0 THEN v_blocked := true; END IF;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_DELIVERIES]: anon read deliveries'; END IF;

  v_blocked := false;
  BEGIN
    PERFORM public.create_statement_delivery_attempt(
      current_setting('app.test_final_stmt_id')::uuid, 'SHARE', NULL, NULL
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON_DELIVERIES]: anon called RPC'; END IF;

  RAISE NOTICE 'PASS [ANON_DELIVERIES]';
END $$;

-- ============================================================================
-- OWNER_DELIVERIES, DRAFT_BLOCK, INVALID_TRANSITIONS, RETRY_HISTORY, IMMUTABILITY, DELETE_ATTACK, AUDIT_LOG
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '81a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_final_id uuid := current_setting('app.test_final_stmt_id')::uuid;
  v_draft_id uuid := current_setting('app.test_draft_stmt_id')::uuid;
  v_del_share uuid;
  v_del_email_fail uuid;
  v_del_email_sent uuid;
  v_stmt_before bigint;
  v_stmt_after bigint;
  v_blocked boolean;
  v_audit_cnt int;
BEGIN
  SELECT total_expense_paise INTO v_stmt_before FROM public.monthly_statements WHERE id = v_final_id;

  -- OWNER SHARE flow: PREPARED -> SHARED
  v_del_share := public.create_statement_delivery_attempt(v_final_id, 'SHARE', NULL, 'Nov 2025 Statement');
  PERFORM * FROM public.mark_statement_delivery_shared(v_del_share);
  RAISE NOTICE 'PASS [OWNER_DELIVERIES]';

  -- DRAFT_BLOCK
  v_blocked := false;
  BEGIN
    PERFORM public.create_statement_delivery_attempt(v_draft_id, 'SHARE', NULL, 'Draft');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DRAFT_BLOCK]: Draft delivery allowed'; END IF;
  RAISE NOTICE 'PASS [DRAFT_BLOCK]';

  -- RETRY_HISTORY: Attempt #1 EMAIL -> FAILED; Attempt #2 EMAIL -> SENT (both preserved)
  v_del_email_fail := public.create_statement_delivery_attempt(v_final_id, 'EMAIL', 'owner@example.com', 'Nov 2025');
  PERFORM * FROM public.mark_statement_delivery_failed(v_del_email_fail, 'SMTP_DOWN', 'SMTP unavailable');

  v_del_email_sent := public.create_statement_delivery_attempt(v_final_id, 'EMAIL', 'owner@example.com', 'Nov 2025');
  PERFORM * FROM public.mark_statement_delivery_sent(v_del_email_sent, 'msg-123');

  IF (SELECT count(*) FROM public.statement_deliveries WHERE id IN (v_del_email_fail, v_del_email_sent)) <> 2 THEN
    RAISE EXCEPTION 'FAIL [RETRY_HISTORY]: Retry did not preserve both records';
  END IF;
  RAISE NOTICE 'PASS [RETRY_HISTORY]';

  -- INVALID_TRANSITIONS: FAILED -> SENT blocked
  v_blocked := false;
  BEGIN
    PERFORM * FROM public.mark_statement_delivery_sent(v_del_email_fail, 'msg-999');
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INVALID_TRANSITIONS]: FAILED -> SENT allowed'; END IF;
  RAISE NOTICE 'PASS [INVALID_TRANSITIONS]';

  -- IMMUTABILITY: Direct UPDATE blocked
  v_blocked := false;
  BEGIN
    UPDATE public.statement_deliveries SET recipient = 'hacked@example.com' WHERE id = v_del_email_sent;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]: Direct UPDATE allowed'; END IF;
  RAISE NOTICE 'PASS [IMMUTABILITY]';

  -- DELETE_ATTACK: Direct DELETE blocked
  v_blocked := false;
  BEGIN
    DELETE FROM public.statement_deliveries WHERE id = v_del_share;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DELETE_ATTACK]: Direct DELETE allowed'; END IF;
  RAISE NOTICE 'PASS [DELETE_ATTACK]';

  -- AUDIT_LOG
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_type = 'statement_delivery'
    AND action IN (
      'STATEMENT_DELIVERY_ATTEMPTED',
      'STATEMENT_DELIVERY_SHARED',
      'STATEMENT_DELIVERY_SENT',
      'STATEMENT_DELIVERY_FAILED'
    );
  IF v_audit_cnt < 4 THEN
    RAISE EXCEPTION 'FAIL [AUDIT_LOG]: Expected >= 4 audit rows, got %', v_audit_cnt;
  END IF;
  RAISE NOTICE 'PASS [AUDIT_LOG]';

  -- Verify no financial mutation
  SELECT total_expense_paise INTO v_stmt_after FROM public.monthly_statements WHERE id = v_final_id;
  IF v_stmt_before <> v_stmt_after THEN
    RAISE EXCEPTION 'FAIL [NO_FINANCIAL_MUTATION]: Statement mutated';
  END IF;
END $$;

-- ============================================================================
-- ADMIN_DELIVERIES
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '81a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE
  v_final_id uuid := current_setting('app.test_final_stmt_id')::uuid;
  v_del uuid;
BEGIN
  v_del := public.create_statement_delivery_attempt(v_final_id, 'SHARE', NULL, 'Admin Share');
  PERFORM * FROM public.mark_statement_delivery_shared(v_del);
  RAISE NOTICE 'PASS [ADMIN_DELIVERIES]';
END $$;

-- ============================================================================
-- MEMBER_DELIVERIES (member sees own deliveries, NOT other members' emails)
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '81a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_final_id uuid := current_setting('app.test_final_stmt_id')::uuid;
  v_del uuid;
  v_other_cnt int;
BEGIN
  v_del := public.create_statement_delivery_attempt(v_final_id, 'SHARE', NULL, 'Member Share');
  PERFORM * FROM public.mark_statement_delivery_shared(v_del);

  SELECT count(*) INTO v_other_cnt
  FROM public.statement_deliveries
  WHERE statement_id = v_final_id
    AND member_id <> '8b000000-0000-0000-0000-000000000003';
  IF v_other_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [MEMBER_DELIVERIES]: Member saw % other-member deliveries', v_other_cnt;
  END IF;
  RAISE NOTICE 'PASS [MEMBER_DELIVERIES]';
END $$;

-- ============================================================================
-- CROSS_TENANT_DELIVERIES
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '82b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_final_id uuid := current_setting('app.test_final_stmt_id')::uuid;
  v_cnt int;
  v_blocked boolean := false;
BEGIN
  SELECT count(*) INTO v_cnt FROM public.statement_deliveries WHERE statement_id = v_final_id;
  IF v_cnt <> 0 THEN
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_DELIVERIES]: Cross-tenant user read % rows', v_cnt;
  END IF;

  BEGIN
    PERFORM public.create_statement_delivery_attempt(v_final_id, 'SHARE', NULL, 'Cross');
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN
    RAISE EXCEPTION 'FAIL [CROSS_TENANT_DELIVERIES]: Cross-tenant user created delivery';
  END IF;
  RAISE NOTICE 'PASS [CROSS_TENANT_DELIVERIES]';
END $$;

ROLLBACK;
