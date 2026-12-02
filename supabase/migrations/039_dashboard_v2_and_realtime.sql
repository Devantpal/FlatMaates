-- Phase 11.2 & 11.3: Enhanced Dashboard Summary (caller paid/share + due utility bills)
-- and Supabase Realtime publication enablement.

CREATE OR REPLACE FUNCTION public.get_flat_dashboard_summary(p_flat_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid uuid;
  v_member_id uuid;
  v_role public.flat_role;
  v_flat record;
  v_month_start timestamptz;
  v_next_month_start timestamptz;
  v_last_month_start timestamptz;
  v_active_members integer := 0;
  v_total_members integer := 0;
  v_current_month_paise bigint := 0;
  v_last_month_paise bigint := 0;
  v_average_monthly_paise bigint := 0;
  v_completed_months_count integer := 0;
  v_caller_paid_this_month_paise bigint := 0;
  v_caller_share_this_month_paise bigint := 0;
  v_shared_balance_paise bigint := 0;
  v_pending_approvals integer := 0;
  v_pending_settlements integer := 0;
  v_pending_personal_repayments integer := 0;
  v_finalized_statements integer := 0;
  v_pending_bills integer := 0;
  v_overdue_bills integer := 0;
  v_personal_given_paise bigint := 0;
  v_personal_received_paise bigint := 0;
  v_personal_net_paise bigint := 0;
  v_personal_owed_to_you_paise bigint := 0;
  v_personal_you_owe_paise bigint := 0;
  v_monthly_series jsonb := '[]'::jsonb;
  v_recent_expenses jsonb := '[]'::jsonb;
  v_recent_personal jsonb := '[]'::jsonb;
  v_active_member_preview jsonb := '[]'::jsonb;
  v_due_bills_preview jsonb := '[]'::jsonb;
BEGIN
  v_uid := auth.uid();
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT fm.id, fm.role
  INTO v_member_id, v_role
  FROM public.flat_members fm
  WHERE fm.flat_id = p_flat_id
    AND fm.user_id = v_uid
    AND fm.status = 'ACTIVE'
  LIMIT 1;

  IF v_member_id IS NULL THEN
    RAISE EXCEPTION 'Access denied: active flat membership required'
      USING ERRCODE = '42501';
  END IF;

  SELECT f.id, f.name, f.description, f.status
  INTO v_flat
  FROM public.flats f
  WHERE f.id = p_flat_id;

  IF v_flat.id IS NULL THEN
    RAISE EXCEPTION 'Flat not found' USING ERRCODE = 'P0002';
  END IF;

  v_month_start := date_trunc('month', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';
  v_next_month_start := v_month_start + interval '1 month';
  v_last_month_start := v_month_start - interval '1 month';

  SELECT
    COUNT(*) FILTER (WHERE fm.status = 'ACTIVE')::integer,
    COUNT(*)::integer
  INTO v_active_members, v_total_members
  FROM public.flat_members fm
  WHERE fm.flat_id = p_flat_id;

  SELECT COALESCE(jsonb_agg(row_to_json(mp)), '[]'::jsonb)
  INTO v_active_member_preview
  FROM (
    SELECT
      fm.id AS member_id,
      COALESCE(NULLIF(trim(fmp.full_name), ''), 'Flatmate') AS full_name,
      fm.role::text AS role
    FROM public.flat_members fm
    LEFT JOIN public.flat_member_profiles fmp ON fmp.id = fm.user_id
    WHERE fm.flat_id = p_flat_id
      AND fm.status = 'ACTIVE'
    ORDER BY fm.joined_at ASC
    LIMIT 5
  ) mp;

  SELECT
    COALESCE(SUM(e.amount_paise) FILTER (
      WHERE e.occurred_at >= v_month_start AND e.occurred_at < v_next_month_start
    ), 0),
    COALESCE(SUM(e.amount_paise) FILTER (
      WHERE e.occurred_at >= v_last_month_start AND e.occurred_at < v_month_start
    ), 0),
    COALESCE(SUM(e.amount_paise) FILTER (
      WHERE e.occurred_at >= v_month_start
        AND e.occurred_at < v_next_month_start
        AND e.payer_member_id = v_member_id
    ), 0),
    COUNT(DISTINCT to_char(e.occurred_at AT TIME ZONE 'UTC', 'YYYY-MM')) FILTER (
      WHERE e.occurred_at < v_month_start
    )::integer,
    CASE
      WHEN COUNT(DISTINCT to_char(e.occurred_at AT TIME ZONE 'UTC', 'YYYY-MM')) FILTER (
        WHERE e.occurred_at < v_month_start
      ) > 0
      THEN (
        COALESCE(SUM(e.amount_paise) FILTER (WHERE e.occurred_at < v_month_start), 0) /
        COUNT(DISTINCT to_char(e.occurred_at AT TIME ZONE 'UTC', 'YYYY-MM')) FILTER (
          WHERE e.occurred_at < v_month_start
        )
      )
      ELSE 0
    END
  INTO
    v_current_month_paise,
    v_last_month_paise,
    v_caller_paid_this_month_paise,
    v_completed_months_count,
    v_average_monthly_paise
  FROM public.expenses e
  WHERE e.flat_id = p_flat_id;

  SELECT COALESCE(SUM(es.amount_paise), 0)
  INTO v_caller_share_this_month_paise
  FROM public.expense_splits es
  JOIN public.expenses e ON e.id = es.expense_id
  WHERE e.flat_id = p_flat_id
    AND es.member_id = v_member_id
    AND e.occurred_at >= v_month_start
    AND e.occurred_at < v_next_month_start;

  SELECT COALESCE(mob.outstanding_balance_paise, 0)
  INTO v_shared_balance_paise
  FROM public.member_outstanding_balances mob
  WHERE mob.flat_id = p_flat_id
    AND mob.member_id = v_member_id;

  v_shared_balance_paise := COALESCE(v_shared_balance_paise, 0);

  SELECT COUNT(*)::integer
  INTO v_pending_approvals
  FROM public.expense_drafts ed
  WHERE ed.flat_id = p_flat_id
    AND ed.status IN ('DRAFT', 'REVIEW_REQUIRED', 'EDITED');

  SELECT COUNT(*)::integer
  INTO v_pending_settlements
  FROM public.settlements s
  WHERE s.flat_id = p_flat_id
    AND s.status = 'PENDING';

  SELECT COUNT(*)::integer
  INTO v_pending_personal_repayments
  FROM public.personal_outstanding_balances pob
  WHERE pob.flat_id = p_flat_id
    AND (pob.debtor_member_id = v_member_id OR pob.creditor_member_id = v_member_id)
    AND pob.outstanding_paise > 0;

  SELECT COUNT(*)::integer
  INTO v_finalized_statements
  FROM public.monthly_statements ms
  WHERE ms.flat_id = p_flat_id
    AND ms.status = 'FINALIZED';

  SELECT
    COUNT(*) FILTER (WHERE bi.status = 'PENDING')::integer,
    COUNT(*) FILTER (WHERE bi.status = 'OVERDUE')::integer
  INTO v_pending_bills, v_overdue_bills
  FROM public.bill_instances bi
  WHERE bi.flat_id = p_flat_id;

  SELECT COALESCE(jsonb_agg(row_to_json(dbp)), '[]'::jsonb)
  INTO v_due_bills_preview
  FROM (
    SELECT
      bi.id,
      COALESCE(rb.name, 'Utility Bill') AS name,
      COALESCE(rb.category::text, 'OTHER') AS category,
      bi.expected_amount_paise,
      bi.due_date,
      bi.status::text AS status
    FROM public.bill_instances bi
    JOIN public.recurring_bills rb ON rb.id = bi.recurring_bill_id
    WHERE bi.flat_id = p_flat_id
      AND bi.status IN ('PENDING', 'OVERDUE')
    ORDER BY bi.due_date ASC
    LIMIT 3
  ) dbp;

  SELECT
    COALESCE(pb.money_given_paise, 0),
    COALESCE(pb.money_received_paise, 0),
    COALESCE(pb.balance_paise, 0)
  INTO
    v_personal_given_paise,
    v_personal_received_paise,
    v_personal_net_paise
  FROM public.personal_balances pb
  WHERE pb.flat_id = p_flat_id
    AND pb.member_id = v_member_id;

  v_personal_given_paise := COALESCE(v_personal_given_paise, 0);
  v_personal_received_paise := COALESCE(v_personal_received_paise, 0);
  v_personal_net_paise := COALESCE(v_personal_net_paise, 0);

  SELECT
    COALESCE(SUM(pob.outstanding_paise) FILTER (WHERE pob.creditor_member_id = v_member_id), 0),
    COALESCE(SUM(pob.outstanding_paise) FILTER (WHERE pob.debtor_member_id = v_member_id), 0)
  INTO
    v_personal_owed_to_you_paise,
    v_personal_you_owe_paise
  FROM public.personal_outstanding_balances pob
  WHERE pob.flat_id = p_flat_id;

  SELECT COALESCE(jsonb_agg(row_to_json(m) ORDER BY m.month_key), '[]'::jsonb)
  INTO v_monthly_series
  FROM (
    SELECT
      to_char(e.occurred_at AT TIME ZONE 'UTC', 'YYYY-MM') AS month_key,
      COALESCE(SUM(e.amount_paise), 0)::bigint AS total_paise
    FROM public.expenses e
    WHERE e.flat_id = p_flat_id
      AND e.occurred_at >= (v_month_start - interval '5 months')
    GROUP BY 1
    ORDER BY 1 ASC
  ) m;

  SELECT COALESCE(jsonb_agg(row_to_json(re)), '[]'::jsonb)
  INTO v_recent_expenses
  FROM (
    SELECT
      e.id,
      e.description,
      e.category::text AS category,
      e.amount_paise,
      e.occurred_at,
      e.payer_member_id,
      COALESCE(NULLIF(trim(fmp.full_name), ''), 'Flatmate') AS payer_name
    FROM public.expenses e
    JOIN public.flat_members fm ON fm.id = e.payer_member_id
    LEFT JOIN public.flat_member_profiles fmp ON fmp.id = fm.user_id
    WHERE e.flat_id = p_flat_id
    ORDER BY e.occurred_at DESC, e.created_at DESC
    LIMIT 5
  ) re;

  SELECT COALESCE(jsonb_agg(row_to_json(rp)), '[]'::jsonb)
  INTO v_recent_personal
  FROM (
    SELECT *
    FROM (
      SELECT
        pt.id,
        'TRANSACTION'::text AS kind,
        pt.amount_paise,
        pt.description,
        pt.occurred_at,
        pt.from_member_id,
        COALESCE(NULLIF(trim(fp.full_name), ''), 'Flatmate') AS from_name,
        pt.to_member_id,
        COALESCE(NULLIF(trim(tp.full_name), ''), 'Flatmate') AS to_name
      FROM public.personal_transactions pt
      JOIN public.flat_members ffm ON ffm.id = pt.from_member_id
      LEFT JOIN public.flat_member_profiles fp ON fp.id = ffm.user_id
      JOIN public.flat_members tfm ON tfm.id = pt.to_member_id
      LEFT JOIN public.flat_member_profiles tp ON tp.id = tfm.user_id
      WHERE pt.flat_id = p_flat_id
        AND pt.status = 'RECORDED'
        AND (pt.from_member_id = v_member_id OR pt.to_member_id = v_member_id)

      UNION ALL

      SELECT
        pr.id,
        'REPAYMENT'::text AS kind,
        pr.amount_paise,
        pr.description,
        pr.occurred_at,
        pr.from_member_id,
        COALESCE(NULLIF(trim(pp.full_name), ''), 'Flatmate') AS from_name,
        pr.to_member_id,
        COALESCE(NULLIF(trim(rp2.full_name), ''), 'Flatmate') AS to_name
      FROM public.personal_repayments pr
      JOIN public.flat_members pfm ON pfm.id = pr.from_member_id
      LEFT JOIN public.flat_member_profiles pp ON pp.id = pfm.user_id
      JOIN public.flat_members rfm ON rfm.id = pr.to_member_id
      LEFT JOIN public.flat_member_profiles rp2 ON rp2.id = rfm.user_id
      WHERE pr.flat_id = p_flat_id
        AND pr.status = 'RECORDED'
        AND (pr.from_member_id = v_member_id OR pr.to_member_id = v_member_id)
    ) combined
    ORDER BY combined.occurred_at DESC
    LIMIT 5
  ) rp;

  RETURN jsonb_build_object(
    'flat', jsonb_build_object(
      'id', v_flat.id,
      'name', v_flat.name,
      'description', v_flat.description,
      'status', v_flat.status::text
    ),
    'caller', jsonb_build_object(
      'member_id', v_member_id,
      'role', v_role::text
    ),
    'members', jsonb_build_object(
      'active_count', v_active_members,
      'total_count', v_total_members,
      'preview', v_active_member_preview
    ),
    'shared_expenses', jsonb_build_object(
      'current_month_paise', v_current_month_paise,
      'last_month_paise', v_last_month_paise,
      'average_monthly_paise', v_average_monthly_paise,
      'completed_months_count', v_completed_months_count,
      'caller_paid_this_month_paise', v_caller_paid_this_month_paise,
      'caller_share_this_month_paise', v_caller_share_this_month_paise,
      'monthly_series', v_monthly_series
    ),
    'shared_balance_paise', v_shared_balance_paise,
    'pending', jsonb_build_object(
      'approvals_count', v_pending_approvals,
      'settlements_count', v_pending_settlements,
      'personal_repayments_count', v_pending_personal_repayments,
      'finalized_statements_count', v_finalized_statements,
      'pending_bills_count', v_pending_bills,
      'overdue_bills_count', v_overdue_bills
    ),
    'due_bills_preview', v_due_bills_preview,
    'personal_summary', jsonb_build_object(
      'given_paise', v_personal_given_paise,
      'received_paise', v_personal_received_paise,
      'net_paise', v_personal_net_paise,
      'owed_to_you_paise', v_personal_owed_to_you_paise,
      'you_owe_paise', v_personal_you_owe_paise
    ),
    'recent_expenses', v_recent_expenses,
    'recent_personal_activity', v_recent_personal
  );
END;
$$;

-- Enable Realtime publication for core financial & notification tables (idempotent)
DO $$
DECLARE
  v_tbl text;
BEGIN
  FOREACH v_tbl IN ARRAY ARRAY[
    'expenses',
    'expense_splits',
    'ledger_entries',
    'settlements',
    'personal_transactions',
    'personal_repayments',
    'bill_instances',
    'recurring_bills',
    'notifications',
    'expense_drafts'
  ]
  LOOP
    BEGIN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', v_tbl);
    EXCEPTION WHEN duplicate_object THEN
      NULL;
    END;
  END LOOP;
END $$;
