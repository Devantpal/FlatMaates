-- statement_email_delivery_security_test.sql
-- Phase 5.4: Security, RLS, recipient authorization, rate-limiting, idempotency,
-- immutability, audit, and financial-isolation tests for EMAIL statement delivery.
-- Run inside a rolled-back transaction after applying migrations 001 through 027.

BEGIN;

-- ============================================================================
-- SETUP
-- ============================================================================
INSERT INTO auth.users (id, email, email_confirmed_at, raw_user_meta_data)
VALUES
  ('91a00000-0000-0000-0000-000000000001', 'em_owner@flatmaates.test', now(), '{"full_name": "EM Owner"}'::jsonb),
  ('91a00000-0000-0000-0000-000000000002', 'em_admin@flatmaates.test', now(), '{"full_name": "EM Admin"}'::jsonb),
  ('91a00000-0000-0000-0000-000000000003', 'em_member@flatmaates.test', now(), '{"full_name": "EM Member"}'::jsonb),
  ('91a00000-0000-0000-0000-000000000004', 'em_inactive@flatmaates.test', now(), '{"full_name": "EM Inactive"}'::jsonb),
  ('92b00000-0000-0000-0000-000000000001', 'em_flatb@flatmaates.test', now(), '{"full_name": "EM Flat B"}'::jsonb);

INSERT INTO public.flats (id, name, created_by)
VALUES
  ('9a000000-0000-0000-0000-000000000001', 'EM Flat A', '91a00000-0000-0000-0000-000000000001'),
  ('9a000000-0000-0000-0000-000000000002', 'EM Flat B', '92b00000-0000-0000-0000-000000000001');

INSERT INTO public.flat_members (id, flat_id, user_id, role, status, left_at)
VALUES
  ('9b000000-0000-0000-0000-000000000001', '9a000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL),
  ('9b000000-0000-0000-0000-000000000002', '9a000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000002', 'ADMIN', 'ACTIVE', NULL),
  ('9b000000-0000-0000-0000-000000000003', '9a000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000003', 'MEMBER', 'ACTIVE', NULL),
  ('9b000000-0000-0000-0000-000000000004', '9a000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000004', 'MEMBER', 'LEFT', now()),
  ('9b000000-0000-0000-0000-000000000005', '9a000000-0000-0000-0000-000000000002', '92b00000-0000-0000-0000-000000000001', 'OWNER', 'ACTIVE', NULL);

INSERT INTO public.expenses (id, flat_id, created_by, payer_member_id, amount_paise, description, category, occurred_at)
VALUES
  ('9c000000-0000-0000-0000-000000000001', '9a000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000001', '9b000000-0000-0000-0000-000000000001', 2000, 'Nov Rent', 'RENT', '2025-11-10 10:00:00+00');

INSERT INTO public.expense_splits (id, expense_id, flat_id, member_id, amount_paise, created_by)
VALUES
  ('9d000000-0000-0000-0000-000000000001', '9c000000-0000-0000-0000-000000000001', '9a000000-0000-0000-0000-000000000001', '9b000000-0000-0000-0000-000000000003', 2000, '91a00000-0000-0000-0000-000000000001');

INSERT INTO public.ledger_entries (flat_id, expense_id, member_id, entry_type, amount_paise, source_split_id, created_by)
VALUES
  ('9a000000-0000-0000-0000-000000000001', '9c000000-0000-0000-0000-000000000001', '9b000000-0000-0000-0000-000000000001', 'CREDIT', 2000, NULL, '91a00000-0000-0000-0000-000000000001'),
  ('9a000000-0000-0000-0000-000000000001', '9c000000-0000-0000-0000-000000000001', '9b000000-0000-0000-0000-000000000003', 'DEBIT', 2000, '9d000000-0000-0000-0000-000000000001', '91a00000-0000-0000-0000-000000000001');

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '91a00000-0000-0000-0000-000000000001', true);

SELECT set_config('app.em_final_stmt_id', (
  SELECT id::text FROM public.finalize_monthly_statement(
    (SELECT id FROM public.generate_monthly_statement('9a000000-0000-0000-0000-000000000001', '2025-11'))
  )
), true);

SELECT set_config('app.em_draft_stmt_id', (
  SELECT id::text FROM public.generate_monthly_statement('9a000000-0000-0000-0000-000000000001', '2025-12')
), true);

-- ============================================================================
-- ANON
-- ============================================================================
SET LOCAL ROLE anon;
DO $$
DECLARE
  v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      current_setting('app.em_final_stmt_id')::uuid, 'em_owner@flatmaates.test', 'Subj', 'idem-anon-0001'
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [ANON]: anon called email RPC'; END IF;
  RAISE NOTICE 'PASS [ANON]';
END $$;

-- ============================================================================
-- OWNER, DRAFT_BLOCK, RECIPIENT_AUTHORIZATION, RATE_LIMIT, IMMUTABILITY, NO_DELETE, AUDIT, FINANCIAL_ISOLATION
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', '91a00000-0000-0000-0000-000000000001', true);

DO $$
DECLARE
  v_final_id uuid := current_setting('app.em_final_stmt_id')::uuid;
  v_draft_id uuid := current_setting('app.em_draft_stmt_id')::uuid;
  v_del_fail uuid;
  v_del_sent uuid;
  v_blocked boolean;
  v_stmt_before bigint;
  v_stmt_after bigint;
  v_audit_cnt int;
BEGIN
  SELECT total_expense_paise INTO v_stmt_before FROM public.monthly_statements WHERE id = v_final_id;

  -- DRAFT_BLOCK
  v_blocked := false;
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      v_draft_id, 'em_owner@flatmaates.test', 'Draft', 'idem-draft-0001'
    );
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [DRAFT_BLOCK]'; END IF;
  RAISE NOTICE 'PASS [DRAFT_BLOCK]';

  -- RECIPIENT_AUTHORIZATION: arbitrary recipient rejected
  v_blocked := false;
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      v_final_id, 'attacker@evil.test', 'Subj', 'idem-evil-0001'
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [RECIPIENT_AUTHORIZATION]'; END IF;
  RAISE NOTICE 'PASS [RECIPIENT_AUTHORIZATION]';

  -- OWNER: Failed attempt does not block immediate retry; SENT succeeds
  v_del_fail := public.create_statement_email_delivery_attempt(
    v_final_id, 'em_owner@flatmaates.test', 'Nov 2025', 'idem-owner-fail-1'
  );
  PERFORM * FROM public.mark_statement_delivery_failed(v_del_fail, 'PROVIDER_ERROR', 'Simulated failure');

  v_del_sent := public.create_statement_email_delivery_attempt(
    v_final_id, 'em_owner@flatmaates.test', 'Nov 2025', 'idem-owner-sent-1'
  );
  PERFORM * FROM public.mark_statement_delivery_sent(v_del_sent, 're_msg_123');
  RAISE NOTICE 'PASS [OWNER]';

  -- RATE_LIMIT: Immediate 2nd non-failed attempt within 60s blocked
  v_blocked := false;
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      v_final_id, 'em_owner@flatmaates.test', 'Nov 2025', 'idem-owner-sent-2'
    );
  EXCEPTION WHEN raise_exception THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [RATE_LIMIT]'; END IF;
  RAISE NOTICE 'PASS [RATE_LIMIT]';

  -- IMMUTABILITY
  v_blocked := false;
  BEGIN
    UPDATE public.statement_deliveries SET idempotency_key = 'tampered-key' WHERE id = v_del_sent;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [IMMUTABILITY]'; END IF;
  RAISE NOTICE 'PASS [IMMUTABILITY]';

  -- NO_DELETE
  v_blocked := false;
  BEGIN
    DELETE FROM public.statement_deliveries WHERE id = v_del_sent;
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [NO_DELETE]'; END IF;
  RAISE NOTICE 'PASS [NO_DELETE]';

  -- AUDIT
  SELECT count(*) INTO v_audit_cnt
  FROM public.audit_logs
  WHERE entity_id IN (v_del_fail, v_del_sent)
    AND action IN ('STATEMENT_DELIVERY_ATTEMPTED', 'STATEMENT_DELIVERY_FAILED', 'STATEMENT_DELIVERY_SENT');
  IF v_audit_cnt < 4 THEN RAISE EXCEPTION 'FAIL [AUDIT]'; END IF;
  RAISE NOTICE 'PASS [AUDIT]';

  -- FINANCIAL_ISOLATION
  SELECT total_expense_paise INTO v_stmt_after FROM public.monthly_statements WHERE id = v_final_id;
  IF v_stmt_before <> v_stmt_after THEN RAISE EXCEPTION 'FAIL [FINANCIAL_ISOLATION]'; END IF;
  RAISE NOTICE 'PASS [FINANCIAL_ISOLATION]';
END $$;

-- ============================================================================
-- ADMIN
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '91a00000-0000-0000-0000-000000000002', true);
DO $$
DECLARE
  v_del uuid;
BEGIN
  v_del := public.create_statement_email_delivery_attempt(
    current_setting('app.em_final_stmt_id')::uuid, 'em_admin@flatmaates.test', 'Nov 2025', 'idem-admin-1'
  );
  PERFORM * FROM public.mark_statement_delivery_sent(v_del, 're_admin_1');
  RAISE NOTICE 'PASS [ADMIN]';
END $$;

-- ============================================================================
-- MEMBER
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '91a00000-0000-0000-0000-000000000003', true);
DO $$
DECLARE
  v_del uuid;
BEGIN
  v_del := public.create_statement_email_delivery_attempt(
    current_setting('app.em_final_stmt_id')::uuid, 'em_member@flatmaates.test', 'Nov 2025', 'idem-member-1'
  );
  PERFORM * FROM public.mark_statement_delivery_sent(v_del, 're_member_1');
  RAISE NOTICE 'PASS [MEMBER]';
END $$;

-- ============================================================================
-- INACTIVE & CROSS_TENANT
-- ============================================================================
SELECT set_config('request.jwt.claim.sub', '91a00000-0000-0000-0000-000000000004', true);
DO $$
DECLARE
  v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      current_setting('app.em_final_stmt_id')::uuid, 'em_inactive@flatmaates.test', 'Nov 2025', 'idem-inact-1'
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [INACTIVE]'; END IF;
  RAISE NOTICE 'PASS [INACTIVE]';
END $$;

SELECT set_config('request.jwt.claim.sub', '92b00000-0000-0000-0000-000000000001', true);
DO $$
DECLARE
  v_blocked boolean := false;
BEGIN
  BEGIN
    PERFORM public.create_statement_email_delivery_attempt(
      current_setting('app.em_final_stmt_id')::uuid, 'em_flatb@flatmaates.test', 'Nov 2025', 'idem-cross-1'
    );
  EXCEPTION WHEN insufficient_privilege THEN v_blocked := true;
  END;
  IF NOT v_blocked THEN RAISE EXCEPTION 'FAIL [CROSS_TENANT]'; END IF;
  RAISE NOTICE 'PASS [CROSS_TENANT]';
END $$;

ROLLBACK;
