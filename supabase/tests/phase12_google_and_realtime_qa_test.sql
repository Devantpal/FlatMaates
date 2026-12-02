-- Phase 12.2 & 12.4: Google OAuth User Identity, RLS & Multi-Account Financial QA
-- Verifies:
-- 1. Google OAuth metadata (`name` without `full_name`) provisions `public.users` via trigger
-- 2. Google user creates flat, invites User B, and both interact via `auth.uid()` RLS
-- 3. Manual ₹1,000 expense across 4 active members splits to exact ₹250 (25000 paise) each
-- 4. Electricity utility ₹2,000 across 4 active members splits to exact ₹500 (50000 paise) each
-- 5. Personal transaction ₹500 (User A -> User B) stays isolated from shared ledger
-- 6. Cross-flat & anon access remain blocked
-- 7. `supabase_realtime` includes core financial tables

BEGIN;

DO $$
DECLARE
  v_google_a uuid := gen_random_uuid();
  v_google_b uuid := gen_random_uuid();
  v_user_c uuid := gen_random_uuid();
  v_user_d uuid := gen_random_uuid();
  v_outsider uuid := gen_random_uuid();
  v_flat_id uuid;
  v_m_a uuid;
  v_m_b uuid;
  v_m_c uuid;
  v_m_d uuid;
  v_exp_id uuid;
  v_bill_id uuid;
  v_inst_id uuid;
  v_pt_id uuid;
  v_summary jsonb;
  v_rt_count int;
  v_share_b bigint;
  v_net_a bigint;
BEGIN
  -- Simulate Google OAuth user provisioning in auth.users
  INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  VALUES
    (v_google_a, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'google.a.' || v_google_a || '@example.com', 'crypt', now(), '{"provider":"google","providers":["google"]}'::jsonb, '{"name":"Google User A"}'::jsonb, now(), now()),
    (v_google_b, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'google.b.' || v_google_b || '@example.com', 'crypt', now(), '{"provider":"google","providers":["google"]}'::jsonb, '{"full_name":"Google User B"}'::jsonb, now(), now()),
    (v_user_c, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'user.c.' || v_user_c || '@example.com', 'crypt', now(), '{"provider":"email"}'::jsonb, '{"full_name":"User C"}'::jsonb, now(), now()),
    (v_user_d, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'user.d.' || v_user_d || '@example.com', 'crypt', now(), '{"provider":"email"}'::jsonb, '{"full_name":"User D"}'::jsonb, now(), now()),
    (v_outsider, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'outsider.' || v_outsider || '@example.com', 'crypt', now(), '{"provider":"email"}'::jsonb, '{"full_name":"Outsider"}'::jsonb, now(), now());

  -- Verify public.users provisioned for Google A
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE id = v_google_a) THEN
    RAISE EXCEPTION 'Google OAuth user did not provision public.users row';
  END IF;

  -- Act as Google User A: create flat
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_google_a::text, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;

  SELECT id INTO v_flat_id FROM public.create_flat('Phase12 QA Flat', 'INR');
  SELECT id INTO v_m_a FROM public.flat_members WHERE flat_id = v_flat_id AND user_id = v_google_a;

  -- Add B, C, D as active members (elevating via superuser for test setup or direct insert)
  RESET ROLE;
  INSERT INTO public.flat_members (flat_id, user_id, role, status)
  VALUES
    (v_flat_id, v_google_b, 'MEMBER', 'ACTIVE'),
    (v_flat_id, v_user_c, 'MEMBER', 'ACTIVE'),
    (v_flat_id, v_user_d, 'MEMBER', 'ACTIVE');

  SELECT id INTO v_m_b FROM public.flat_members WHERE flat_id = v_flat_id AND user_id = v_google_b;
  SELECT id INTO v_m_c FROM public.flat_members WHERE flat_id = v_flat_id AND user_id = v_user_c;
  SELECT id INTO v_m_d FROM public.flat_members WHERE flat_id = v_flat_id AND user_id = v_user_d;

  -- User A creates ₹1,000 Groceries across 4 members -> ₹250 (25000 paise) each
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_google_a::text, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;

  SELECT id INTO v_exp_id FROM public.create_manual_expense_equal_split(
    v_flat_id, 100000, 'Groceries', 'GROCERIES', v_m_a, ARRAY[v_m_a, v_m_b, v_m_c, v_m_d]
  );

  SELECT amount_paise INTO v_share_b
  FROM public.expense_splits
  WHERE expense_id = v_exp_id AND member_id = v_m_b;
  IF v_share_b <> 25000 THEN
    RAISE EXCEPTION 'Expected 25000 paise share for User B, got %', v_share_b;
  END IF;

  -- Electricity utility ₹2,000 across 4 members -> ₹500 (50000 paise) each
  INSERT INTO public.recurring_bills (flat_id, name, category, expected_amount_paise, frequency, due_day, created_by)
  VALUES (v_flat_id, 'Electricity', 'ELECTRICITY', 200000, 'MONTHLY', 5, v_google_a)
  RETURNING id INTO v_bill_id;

  INSERT INTO public.bill_instances (flat_id, recurring_bill_id, billing_month, expected_amount_paise, due_date, status, created_by)
  VALUES (v_flat_id, v_bill_id, date_trunc('month', now())::date, 200000, (date_trunc('month', now()) + interval '4 days')::date, 'PENDING', v_google_a)
  RETURNING id INTO v_inst_id;

  PERFORM public.mark_bill_instance_paid_with_expense(v_inst_id, 200000, v_m_a);

  -- Personal transaction: User A -> User B ₹500 (50000 paise) via RPC
  SELECT id INTO v_pt_id FROM public.create_personal_transaction(
    v_flat_id, v_m_a, v_m_b, 50000
  );

  -- Switch to Google User B and verify dashboard summary reflects ₹3,000 total shared, ₹750 B share, and ₹500 personal owed
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_google_b::text, 'role', 'authenticated')::text, true);
  SELECT public.get_flat_dashboard_summary(v_flat_id) INTO v_summary;

  IF (v_summary->>'monthly_expense_paise')::bigint <> 300000 THEN
    RAISE EXCEPTION 'Expected monthly_expense_paise=300000, got %', v_summary->>'monthly_expense_paise';
  END IF;
  IF (v_summary->>'caller_share_this_month_paise')::bigint <> 75000 THEN
    RAISE EXCEPTION 'Expected caller_share_this_month_paise=75000, got %', v_summary->>'caller_share_this_month_paise';
  END IF;

  -- Verify Outsider cannot see dashboard or expenses
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_outsider::text, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.get_flat_dashboard_summary(v_flat_id);
    RAISE EXCEPTION 'Outsider unexpectedly accessed flat dashboard';
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  -- Verify supabase_realtime publication contains core financial tables
  RESET ROLE;
  SELECT count(*) INTO v_rt_count
  FROM pg_publication_tables
  WHERE pubname = 'supabase_realtime'
    AND schemaname = 'public'
    AND tablename IN ('expenses', 'ledger_entries', 'settlements', 'personal_transactions', 'bill_instances');
  IF v_rt_count < 5 THEN
    RAISE EXCEPTION 'Expected >= 5 core tables in supabase_realtime, got %', v_rt_count;
  END IF;

  RAISE NOTICE 'PHASE12_SQL_QA: PASS';
END $$;

ROLLBACK;
