# FlatMaates — Database Release Guide

## Target Environment
- **Supabase Project Ref**: `qhffrpqgsjvvqjetfenc`
- **Applied Migrations**: `001_extensions.sql` through `037_flat_dashboard_summary.sql` (`37` total)

## Migration Procedure
1. Author additive, idempotent SQL migration (`038_*.sql`) with explicit `SET search_path = public, pg_temp` on any `SECURITY DEFINER` function.
2. Never weaken RLS, grant `anon` access to financial tables, or expose `service_role` to clients.
3. Apply migration to `qhffrpqgsjvvqjetfenc` and verify `supabase_migrations.schema_migrations`.
4. Run all `supabase/tests/*.sql` suites (`24/24 PASS` required).

## Key Security Invariants
- All 25 `public` tables have Row-Level Security (`relrowsecurity = true`) enabled.
- All `SECURITY DEFINER` functions pin `search_path`.
- Financial ledger entries and finalized monthly statements are immutable.
- `get_flat_dashboard_summary(uuid)` enforces `auth.uid()` and `ACTIVE` flat membership.
