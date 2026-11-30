# Development Roadmap — FlatMaates

## Phase 0: Project Initialization & Engineering Foundation (Complete)
- Feature-first Flutter project structure (`app/`, `core/`, `data/`, `features/`)
- Material 3, Riverpod, `go_router`, Drift (`sync_outbox`), Supabase client foundation
- `--dart-define` environment configuration (`development`, `staging`, `production`)
- `Money` (integer paise), `AppFailure`, `Result<T>`, `SecureStorageService`
- Architecture, domain, security, lifecycle, and database documentation

## Phase 1: Database Schema, RLS & Authentication (Complete)
- PostgreSQL SQL migrations (`001_extensions.sql` – `007_rls_policies.sql`) for `users`, `flats`, `flat_members`, `member_presence`, `audit_logs`
- RLS tenant-isolation policies & helper functions (`is_flat_member`, `has_flat_role`) + `rls_security_test.sql`
- Auth feature (`AuthRepository`, `SupabaseAuthRepository`, `AuthValidators`, `AuthController`, `LoginScreen`, `RegisterScreen`, `GoRouter` auth guard)
- Domain models for `FlatRole`, `MembershipStatus`, `PresenceStatus`, `PresenceRange`

## Phase 2: Flat, Members & Presence (Implemented — Pending Live Supabase Verification)
- Transactional flat creation (`create_flat`) and hashed invite system (`flat_invites`, `create_flat_invite`, `revoke_flat_invite`, `join_flat_with_invite`)
- Member & role management (`change_member_role`, `transfer_flat_ownership`, `leave_flat`, `remove_member`) with last-OWNER protection
- Member presence (`set_member_presence`) and Phase 2 Flutter screens (`/flats`, `/flats/create`, `/flats/join`, `/flats/:flatId`, `/flats/:flatId/members`, `/flats/:flatId/invite`, `/flats/:flatId/presence`)
- Drift offline cache tables (`CachedFlats`, `CachedFlatMembers`) and Phase 2 SQL/Flutter test suites

## Phase 3: Recurring Bills, Expenses, Splits & Immutable Ledger (Backend + Domain Complete)
- `015_recurring_bills.sql` & `016_bill_instances.sql` (`bills` domain/repo/providers/Drift cache)
- `017_payment_events.sql` (`payments` domain/repo/providers/Drift cache)
- `018_expense_drafts.sql` & `019_expenses.sql` (`expenses` domain/repo/providers/Drift cache)
- `020_expense_splits.sql` (`expense_splits` atomic RPC, domain/repo/providers/Drift cache)
- `021_ledger_entries.sql` (`ledger` immutable two-sided `CREDIT`/`DEBIT` accounting, `create_ledger_entries_from_expense` RPC, Drift cache)

## Phase 4: Balances, Settlements & Monthly Statements (4.1 Complete; 4.2+ Next)
- **4.1 Member Balances (Implemented)**: `022_member_balances.sql` derived `security_invoker` VIEW over `ledger_entries` (`balance_paise = SUM(CREDIT) - SUM(DEBIT)`), read-only `balance` repository/providers, `CachedMemberBalances` (Drift v10)
- **4.2+ Next**: Settlement state machine (`settlements` feature), monthly closing, `monthly_statements`, and Resend email delivery (`statements` feature)

## Phase 5: Android Payment Detection & Native Integrations
- Android `NotificationListenerService` (local-only raw text)
- Android UPI Intent integration
- On-device OCR & FCM notifications
