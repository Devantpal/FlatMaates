-- ============================================================================
-- Phase 18: Remote Security & Tenant-Isolation Verification Suite
-- ============================================================================
-- Runs inside a transaction and rolls back all synthetic test data.
-- Uses SET LOCAL ROLE anon / authenticated to enforce real RLS policies.

BEGIN;

CREATE TEMP TABLE _p18_results (
  idx int PRIMARY KEY,
  assertion text NOT NULL,
  status text NOT NULL,
  detail text
) ON COMMIT DROP;

DO $$
DECLARE
  v_owner_a uuid := gen_random_uuid();
  v_admin_a uuid := gen_random_uuid();
  v_member_a uuid := gen_random_uuid();
  v_owner_b uuid := gen_random_uuid();

  v_flat_a uuid := gen_random_uuid();
  v_flat_b uuid := gen_random_uuid();

  v_owner_a_mid uuid;
  v_admin_a_mid uuid;
  v_member_a_mid uuid;
  v_owner_b_mid uuid;

  v_exp1 public.expenses;
  v_exp2 public.expenses;
  v_cnt bigint;
  v_bal bigint;
  v_err text;
  v_ok boolean;
BEGIN
  -- Seed synthetic auth users & two isolated flats (A and B)
  INSERT INTO auth.users (id, email) VALUES
    (v_owner_a, 'p18_owner_a@example.com'),
    (v_admin_a, 'p18_admin_a@example.com'),
    (v_member_a, 'p18_member_a@example.com'),
    (v_owner_b, 'p18_owner_b@example.com');

  INSERT INTO public.flats (id, name, created_by) VALUES
    (v_flat_a, 'Phase 18 Flat A', v_owner_a),
    (v_flat_b, 'Phase 18 Flat B', v_owner_b);

  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_a, v_owner_a, 'OWNER', 'ACTIVE') RETURNING id INTO v_owner_a_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_a, v_admin_a, 'ADMIN', 'ACTIVE') RETURNING id INTO v_admin_a_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_a, v_member_a, 'MEMBER', 'ACTIVE') RETURNING id INTO v_member_a_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_b, v_owner_b, 'OWNER', 'ACTIVE') RETURNING id INTO v_owner_b_mid;

  -- Create two expenses in Flat A as Owner A (Rs 1200 and Rs 600)
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

  SELECT * INTO v_exp1 FROM public.create_manual_expense_equal_split(
    v_flat_a, 120000, 'P18 Internet', 'WIFI',
    v_owner_a_mid, ARRAY[v_owner_a_mid, v_admin_a_mid, v_member_a_mid], now()
  );
  SELECT * INTO v_exp2 FROM public.create_manual_expense_equal_split(
    v_flat_a, 60000, 'P18 Water', 'WATER',
    v_owner_a_mid, ARRAY[v_owner_a_mid, v_admin_a_mid, v_member_a_mid], now()
  );

  -- 1. Anonymous access denied
  SET LOCAL ROLE anon;
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claim.role', 'anon', true);
  v_ok := true;
  BEGIN
    SELECT count(*) INTO v_cnt FROM public.flats WHERE id IN (v_flat_a, v_flat_b);
    IF v_cnt <> 0 THEN v_ok := false; END IF;
  EXCEPTION WHEN insufficient_privilege THEN
    v_ok := true;
  END;
  BEGIN
    PERFORM public.cancel_expense(v_exp1.id, 'anon');
    v_ok := false;
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;
  BEGIN
    PERFORM public.log_pdf_export_event(v_flat_a, 'PDF_STATEMENT_GENERATED', NULL, '{}'::jsonb);
    v_ok := false;
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;
  RESET ROLE;
  ASSERT v_ok, '1. anon access must be denied';
  INSERT INTO _p18_results VALUES (1, 'anonymous_access_denied', 'PASS', 'anon blocked from tables and RPCs');

  -- 2. Cross-flat access denied (Owner B querying Flat A under authenticated RLS)
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_b::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  SELECT count(*) INTO v_cnt FROM public.flats WHERE id = v_flat_a;
  ASSERT v_cnt = 0, '2. cross-flat flats query leaked rows';
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '2. cross-flat expenses query leaked rows';
  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '2. cross-flat balances query leaked rows';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (2, 'cross_flat_access_denied', 'PASS', 'Flat B owner sees 0 rows for Flat A');

  -- 3. Non-owner cannot perform owner-only management
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_admin_a::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.change_member_role(v_member_a_mid, 'ADMIN'::public.flat_role);
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '3a. ADMIN must not change_member_role';
  v_ok := false;
  BEGIN
    PERFORM public.transfer_flat_ownership(v_flat_a, v_admin_a_mid);
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '3b. ADMIN must not transfer_flat_ownership';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (3, 'non_owner_cannot_perform_owner_management', 'PASS', 'ADMIN blocked from change_member_role & transfer_flat_ownership');

  -- 4. Member cannot remove arbitrary members
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_member_a::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.remove_member_with_reason(v_admin_a_mid, 'Member overreach');
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '4. MEMBER must not remove another member';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (4, 'member_cannot_remove_arbitrary_members', 'PASS', 'MEMBER blocked from remove_member_with_reason');

  -- 6a. Owner cannot remove themselves via remove_member_with_reason & last owner cannot leave_flat
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.remove_member_with_reason(v_owner_a_mid, 'Self remove');
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT;
    v_ok := (v_err LIKE '%Cannot remove yourself%');
  END;
  ASSERT v_ok, '6a. Owner must not remove themselves';
  v_ok := false;
  BEGIN
    PERFORM public.leave_flat(v_flat_a);
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '6b. Last owner must not leave_flat';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (6, 'owner_cannot_remove_self_and_last_owner_protected', 'PASS', 'Self-removal & last-owner leave_flat blocked');

  -- 9. Unauthorized expense cancellation denied (MEMBER)
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_member_a::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.cancel_expense(v_exp1.id, 'Member attempt');
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '9. MEMBER must not cancel expense';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (9, 'unauthorized_expense_cancellation_denied', 'PASS', 'MEMBER blocked from cancel_expense');

  -- 15. Cross-tenant cancellation denied (Owner B)
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_b::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.cancel_expense(v_exp1.id, 'Cross-tenant attempt');
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '15. Cross-tenant cancel_expense must fail';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (15, 'cross_tenant_cancellation_denied', 'PASS', 'Flat B owner blocked from cancelling Flat A expense');

  -- 10. Authorized ADMIN & OWNER cancellation succeeds
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_admin_a::text, true);
  PERFORM public.cancel_expense(v_exp1.id, 'Duplicate internet bill');
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  PERFORM public.cancel_expense(v_exp2.id, 'Entered by mistake');
  RESET ROLE;
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE id IN (v_exp1.id, v_exp2.id) AND status = 'CANCELLED';
  ASSERT v_cnt = 2, '10. Both expenses must be CANCELLED';
  INSERT INTO _p18_results VALUES (10, 'authorized_owner_admin_cancellation_succeeds', 'PASS', 'ADMIN & OWNER cancelled expenses cleanly');

  -- 11. Cancelled expenses excluded from active balance calculations
  SELECT COALESCE(SUM(ABS(outstanding_balance_paise)), 0) INTO v_bal
  FROM public.member_outstanding_balances
  WHERE flat_id = v_flat_a;
  ASSERT v_bal = 0, '11. Cancelled expenses must yield 0 active balance';
  INSERT INTO _p18_results VALUES (11, 'cancelled_expense_excluded_from_active_balances', 'PASS', 'member_outstanding_balances = 0 after cancellation');

  -- 12. Cancelled expense remains auditable
  SELECT count(*) INTO v_cnt FROM public.audit_logs
  WHERE flat_id = v_flat_a AND action = 'EXPENSE_CANCELLED' AND entity_id = v_exp1.id
    AND after_data->>'reason' = 'Duplicate internet bill';
  ASSERT v_cnt = 1, '12. EXPENSE_CANCELLED audit_log missing';
  INSERT INTO _p18_results VALUES (12, 'cancelled_expense_remains_auditable', 'PASS', 'audit_logs recorded EXPENSE_CANCELLED with reason');

  -- 13. Direct DELETE remains blocked
  v_ok := false;
  BEGIN
    DELETE FROM public.expenses WHERE id = v_exp1.id;
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '13. Direct DELETE on expenses must fail';
  INSERT INTO _p18_results VALUES (13, 'direct_delete_remains_blocked', 'PASS', 'DELETE FROM public.expenses blocked by trigger');

  -- 14. Financial immutability remains protected
  v_ok := false;
  BEGIN
    UPDATE public.expenses SET amount_paise = 999 WHERE id = v_exp1.id;
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '14. Mutating amount_paise must fail';
  INSERT INTO _p18_results VALUES (14, 'financial_immutability_protected', 'PASS', 'UPDATE amount_paise blocked by trigger');

  -- 5. Owner can remove eligible members
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  PERFORM public.remove_member_with_reason(v_member_a_mid, 'Moved out');
  RESET ROLE;
  ASSERT EXISTS (SELECT 1 FROM public.flat_members WHERE id = v_member_a_mid AND status = 'LEFT'), '5. Member should be LEFT';
  INSERT INTO _p18_results VALUES (5, 'owner_can_remove_eligible_members', 'PASS', 'OWNER removed MEMBER with reason');

  -- 7. Removed member loses active-flat access
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_member_a::text, true);
  SELECT count(*) INTO v_cnt FROM public.flats WHERE id = v_flat_a;
  ASSERT v_cnt = 0, '7a. Removed member must not see Flat A';
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '7b. Removed member must not see Flat A expenses';
  SELECT count(*) INTO v_cnt FROM public.member_outstanding_balances WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '7c. Removed member must not see Flat A balances';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (7, 'removed_member_loses_active_flat_access', 'PASS', 'LEFT member sees 0 rows in Flat A');

  -- 8. Historical records remain intact after removal
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 2, '8a. Historical expenses must remain intact';
  SELECT count(*) INTO v_cnt FROM public.ledger_entries WHERE flat_id = v_flat_a;
  ASSERT v_cnt >= 4, '8b. Historical ledger_entries must remain intact';
  INSERT INTO _p18_results VALUES (8, 'historical_records_remain_intact_after_removal', 'PASS', 'Expenses & ledger_entries preserved after removal');

  -- 16. PDF export audit RPC cannot be abused cross-tenant or with invalid action
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_b::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.log_pdf_export_event(v_flat_a, 'PDF_STATEMENT_GENERATED', NULL, '{}'::jsonb);
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '16a. Cross-tenant log_pdf_export_event must fail';
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  v_ok := false;
  BEGIN
    PERFORM public.log_pdf_export_event(v_flat_a, 'ARBITRARY_EVENT', NULL, '{}'::jsonb);
  EXCEPTION WHEN OTHERS THEN
    v_ok := true;
  END;
  ASSERT v_ok, '16b. Invalid PDF action must fail';
  PERFORM public.log_pdf_export_event(v_flat_a, 'PDF_STATEMENT_GENERATED', NULL, '{"period":"2026-12"}'::jsonb);
  RESET ROLE;
  INSERT INTO _p18_results VALUES (16, 'pdf_export_audit_rpc_protected', 'PASS', 'Cross-tenant & invalid actions rejected; valid Flat A audit succeeded');

  -- 17. PDF-related data access respects flat membership
  SET LOCAL ROLE authenticated;
  PERFORM set_config('request.jwt.claim.sub', v_owner_a::text, true);
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 2, '17a. Owner A must see Flat A expenses';
  PERFORM set_config('request.jwt.claim.sub', v_owner_b::text, true);
  SELECT count(*) INTO v_cnt FROM public.expenses WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '17b. Owner B must see 0 Flat A expenses';
  SELECT count(*) INTO v_cnt FROM public.personal_transactions WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '17c. Owner B must see 0 Flat A personal_transactions';
  SELECT count(*) INTO v_cnt FROM public.settlements WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '17d. Owner B must see 0 Flat A settlements';
  SELECT count(*) INTO v_cnt FROM public.bill_instances WHERE flat_id = v_flat_a;
  ASSERT v_cnt = 0, '17e. Owner B must see 0 Flat A bill_instances';
  RESET ROLE;
  INSERT INTO _p18_results VALUES (17, 'pdf_data_access_respects_membership', 'PASS', 'User A reads Flat A; User B gets 0 rows for Flat A');
END $$;

SELECT idx, assertion, status, detail FROM _p18_results ORDER BY idx;

ROLLBACK;
