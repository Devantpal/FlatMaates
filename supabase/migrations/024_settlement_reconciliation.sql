-- 024_settlement_reconciliation.sql
-- Phase 4.3: Read-only derived Settlement Reconciliation / Outstanding Balances view.
-- Uses security_invoker = true so underlying RLS policies enforce tenant isolation.

CREATE OR REPLACE VIEW public.member_outstanding_balances
WITH (security_invoker = true)
AS
WITH ledger_agg AS (
  SELECT
    le.flat_id,
    le.member_id,
    COALESCE(SUM(CASE WHEN le.entry_type = 'CREDIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS credit_paise,
    COALESCE(SUM(CASE WHEN le.entry_type = 'DEBIT' THEN le.amount_paise ELSE 0 END), 0)::bigint AS debit_paise
  FROM public.ledger_entries le
  GROUP BY le.flat_id, le.member_id
),
settlement_paid_agg AS (
  SELECT
    s.flat_id,
    s.from_member_id AS member_id,
    COALESCE(SUM(s.amount_paise), 0)::bigint AS paid_paise
  FROM public.settlements s
  WHERE s.status = 'COMPLETED'
  GROUP BY s.flat_id, s.from_member_id
),
settlement_received_agg AS (
  SELECT
    s.flat_id,
    s.to_member_id AS member_id,
    COALESCE(SUM(s.amount_paise), 0)::bigint AS received_paise
  FROM public.settlements s
  WHERE s.status = 'COMPLETED'
  GROUP BY s.flat_id, s.to_member_id
)
SELECT
  fm.flat_id,
  fm.id AS member_id,
  COALESCE(la.credit_paise, 0)::bigint AS ledger_credit_paise,
  COALESCE(la.debit_paise, 0)::bigint AS ledger_debit_paise,
  (COALESCE(la.credit_paise, 0) - COALESCE(la.debit_paise, 0))::bigint AS ledger_balance_paise,
  COALESCE(sp.paid_paise, 0)::bigint AS settlement_paid_paise,
  COALESCE(sr.received_paise, 0)::bigint AS settlement_received_paise,
  (
    (COALESCE(la.credit_paise, 0) - COALESCE(la.debit_paise, 0))
    + COALESCE(sp.paid_paise, 0)
    - COALESCE(sr.received_paise, 0)
  )::bigint AS outstanding_balance_paise
FROM public.flat_members fm
LEFT JOIN ledger_agg la
  ON la.flat_id = fm.flat_id AND la.member_id = fm.id
LEFT JOIN settlement_paid_agg sp
  ON sp.flat_id = fm.flat_id AND sp.member_id = fm.id
LEFT JOIN settlement_received_agg sr
  ON sr.flat_id = fm.flat_id AND sr.member_id = fm.id
WHERE fm.status = 'ACTIVE';

REVOKE ALL ON public.member_outstanding_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.member_outstanding_balances TO authenticated;
