-- 022_member_balances.sql
-- Phase 4.1: Read-only derived Member Balances view over immutable ledger_entries.
-- Uses security_invoker = true so underlying flat_members and ledger_entries RLS policies apply.

CREATE OR REPLACE VIEW public.member_balances
WITH (security_invoker = true)
AS
SELECT
  fm.flat_id,
  fm.id AS member_id,
  COALESCE(
    SUM(
      CASE
        WHEN le.entry_type = 'CREDIT' THEN le.amount_paise
        ELSE 0
      END
    ),
    0
  )::bigint AS credit_paise,
  COALESCE(
    SUM(
      CASE
        WHEN le.entry_type = 'DEBIT' THEN le.amount_paise
        ELSE 0
      END
    ),
    0
  )::bigint AS debit_paise,
  (
    COALESCE(
      SUM(
        CASE
          WHEN le.entry_type = 'CREDIT' THEN le.amount_paise
          ELSE 0
        END
      ),
      0
    )
    -
    COALESCE(
      SUM(
        CASE
          WHEN le.entry_type = 'DEBIT' THEN le.amount_paise
          ELSE 0
        END
      ),
      0
    )
  )::bigint AS balance_paise
FROM public.flat_members fm
LEFT JOIN public.ledger_entries le
  ON le.flat_id = fm.flat_id
 AND le.member_id = fm.id
WHERE fm.status = 'ACTIVE'
GROUP BY fm.flat_id, fm.id;

REVOKE ALL ON public.member_balances FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.member_balances TO authenticated;
