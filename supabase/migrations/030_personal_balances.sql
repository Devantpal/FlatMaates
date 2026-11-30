-- 030_personal_balances.sql
-- Phase 6.2: Read-only derived Personal Balance Aggregation view.
-- Uses security_invoker = true so underlying RLS on flat_members and
-- personal_transactions enforces tenant isolation.

CREATE OR REPLACE VIEW public.personal_balances
WITH (security_invoker = true)
AS
WITH given_agg AS (
  SELECT
    pt.flat_id,
    pt.from_member_id AS member_id,
    COALESCE(SUM(pt.amount_paise), 0)::bigint AS given_paise
  FROM public.personal_transactions pt
  WHERE pt.status = 'RECORDED'
  GROUP BY pt.flat_id, pt.from_member_id
),
received_agg AS (
  SELECT
    pt.flat_id,
    pt.to_member_id AS member_id,
    COALESCE(SUM(pt.amount_paise), 0)::bigint AS received_paise
  FROM public.personal_transactions pt
  WHERE pt.status = 'RECORDED'
  GROUP BY pt.flat_id, pt.to_member_id
)
SELECT
  fm.flat_id,
  fm.id AS member_id,
  COALESCE(ga.given_paise, 0)::bigint AS money_given_paise,
  COALESCE(ra.received_paise, 0)::bigint AS money_received_paise,
  (COALESCE(ra.received_paise, 0) - COALESCE(ga.given_paise, 0))::bigint AS balance_paise
FROM public.flat_members fm
LEFT JOIN given_agg ga
  ON ga.flat_id = fm.flat_id AND ga.member_id = fm.id
LEFT JOIN received_agg ra
  ON ra.flat_id = fm.flat_id AND ra.member_id = fm.id
WHERE fm.status = 'ACTIVE';

REVOKE ALL ON public.personal_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.personal_balances TO authenticated;
