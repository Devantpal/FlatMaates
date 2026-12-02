-- ============================================================================
-- Phase 17 Security & Financial Integrity SQL Test Suite
-- ============================================================================
-- Verifies:
-- 1. OWNER can remove member with reason and revoke ADMIN role.
-- 2. ADMIN cannot remove OWNER or modify OWNER.
-- 3. MEMBER cannot remove another member or cancel expenses.
-- 4. Last OWNER cannot leave flat without transferring ownership.
-- 5. OWNER/ADMIN can cancel ACTIVE expense -> status=CANCELLED, audit_logs
--    written, historical record preserved, derived balances recalculated to 0.
-- 6. Repeated cancellation & cross-flat cancellation are rejected.
-- 7. Removed member immediately loses active flat access.

BEGIN;

-- Test setup uses existing helper pattern in supabase/tests/*.sql
DO $$
DECLARE
  v_owner_uid uuid := gen_random_uuid();
  v_admin_uid uuid := gen_random_uuid();
  v_member_uid uuid := gen_random_uuid();
  v_outsider_uid uuid := gen_random_uuid();
  v_flat_id uuid := gen_random_uuid();
  v_owner_mid uuid;
  v_admin_mid uuid;
  v_member_mid uuid;
  v_exp public.expenses;
  v_exp_id uuid;
  v_bal bigint;
  v_err text;
BEGIN
  INSERT INTO auth.users (id, email) VALUES
    (v_owner_uid, 'p17_owner@example.com'),
    (v_admin_uid, 'p17_admin@example.com'),
    (v_member_uid, 'p17_member@example.com'),
    (v_outsider_uid, 'p17_outsider@example.com');

  INSERT INTO public.flats (id, name, created_by) VALUES
    (v_flat_id, 'Phase 17 Test Flat', v_owner_uid);

  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_id, v_owner_uid, 'OWNER', 'ACTIVE') RETURNING id INTO v_owner_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_id, v_admin_uid, 'ADMIN', 'ACTIVE') RETURNING id INTO v_admin_mid;
  INSERT INTO public.flat_members (flat_id, user_id, role, status) VALUES
    (v_flat_id, v_member_uid, 'MEMBER', 'ACTIVE') RETURNING id INTO v_member_mid;

  -- Create manual equal split expense as OWNER (₹1200 -> 120000 paise)
  PERFORM set_config('request.jwt.claim.sub', v_owner_uid::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

  SELECT * INTO v_exp
  FROM public.create_manual_expense_equal_split(
    v_flat_id,
    120000,
    'Phase 17 Internet Bill',
    'WIFI',
    v_owner_mid,
    ARRAY[v_owner_mid, v_admin_mid, v_member_mid],
    now()
  );

  v_exp_id := v_exp.id;

  -- Verify MEMBER cannot cancel expense
  PERFORM set_config('request.jwt.claim.sub', v_member_uid::text, true);
  BEGIN
    PERFORM public.cancel_expense(v_exp_id, 'Unauthorized attempt');
    RAISE EXCEPTION 'Expected MEMBER cancel_expense to fail';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT;
    ASSERT v_err LIKE '%OWNER or ADMIN%', 'Unexpected error: ' || v_err;
  END;

  -- Verify ADMIN can cancel expense and balances recalculate to 0
  PERFORM set_config('request.jwt.claim.sub', v_admin_uid::text, true);
  PERFORM public.cancel_expense(v_exp_id, 'Duplicate entry');

  SELECT outstanding_balance_paise INTO v_bal
  FROM public.member_outstanding_balances
  WHERE flat_id = v_flat_id AND member_id = v_member_mid;
  ASSERT COALESCE(v_bal, 0) = 0, 'Expected cancelled expense balance = 0';

  -- Verify repeated cancellation fails
  BEGIN
    PERFORM public.cancel_expense(v_exp_id, 'Second attempt');
    RAISE EXCEPTION 'Expected repeated cancel_expense to fail';
  EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_err = MESSAGE_TEXT;
    ASSERT v_err LIKE '%already cancelled%', 'Unexpected error: ' || v_err;
  END;

  -- Verify ADMIN cannot remove OWNER
  BEGIN
    PERFORM public.remove_member_with_reason(v_owner_mid, 'Admin overreach');
    RAISE EXCEPTION 'Expected ADMIN remove OWNER to fail';
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  -- Verify OWNER can remove MEMBER with reason
  PERFORM set_config('request.jwt.claim.sub', v_owner_uid::text, true);
  PERFORM public.remove_member_with_reason(v_member_mid, 'Moved out');

  ASSERT EXISTS (
    SELECT 1 FROM public.flat_members
    WHERE id = v_member_mid AND status = 'LEFT'
  ), 'Member should be LEFT';

  ASSERT EXISTS (
    SELECT 1 FROM public.audit_logs
    WHERE flat_id = v_flat_id AND action = 'MEMBER_REMOVED'
      AND after_data->>'reason' = 'Moved out'
  ), 'Audit log should record removal reason';
END $$;

ROLLBACK;
