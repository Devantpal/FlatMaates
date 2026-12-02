# Security Architecture — FlatMaates

## 1. Threat Model & Core Guarantees

FlatMaates processes personal and shared-flat financial records. Security is enforced at the database and server boundary—**never** by trusting the Flutter client UI.

---

## 2. Authentication & Authorization (Phase 1)

- **Authentication**: Handled exclusively by **Supabase Auth** (`auth.users` + JWT sessions).
- **Profile Provisioning**: `public.users` rows are created server-side by the `on_auth_user_created` trigger (`SECURITY DEFINER`, `SET search_path = public, auth, pg_temp`) so clients cannot forge profile rows for other user IDs.
- **Authorization (RLS)**: Enabled on all Phase 1 tables (`users`, `flats`, `flat_members`, `member_presence`, `audit_logs`) in `supabase/migrations/007_rls_policies.sql`.
- **RLS Helper Functions**:
  - `public.is_flat_member(p_flat_id, p_user_id)` (`SECURITY DEFINER`, `SET search_path = public, pg_temp`)
  - `public.has_flat_role(p_flat_id, p_user_id, p_roles)` (`SECURITY DEFINER`, `SET search_path = public, pg_temp`)
- **Tenant Isolation**:
  - Users can only `SELECT` flats and memberships where they have an `ACTIVE` `flat_members` row.
  - Role authority matrix (enforced in `007_rls_policies.sql`):
    - `OWNER`: update flat config & archive flat (`ARCHIVED`), add `MEMBER`, promote/demote `MEMBER`/`ADMIN`, mark any member `LEFT`, manage flat presence.
    - `ADMIN`: update flat config while `status = 'ACTIVE'` (cannot archive flat), add `MEMBER`, update only `MEMBER` rows (e.g., mark `LEFT`), manage flat presence; **cannot** modify `OWNER` or other `ADMIN` rows and **cannot** grant `OWNER`/`ADMIN`.
    - `MEMBER`: read own flat/memberships/co-members/presence/audit logs, manage own `member_presence`, insert own `audit_logs` for active flat; **cannot** modify `flats` or `flat_members`.
  - Immutable foreign/ownership columns (`flats.created_by`, `flat_members.flat_id`, `flat_members.user_id`, `flat_members.joined_at`, `member_presence.flat_member_id`) are protected by `BEFORE UPDATE` triggers.
  - `DELETE` policies are intentionally omitted on all Phase 1 tables; `anon` has no permissive policies and no `EXECUTE` grants on RLS helper functions.
- **Co-Member Profile Privacy**:
  - `public.users` has `users_select_self` (`id = auth.uid()`), so direct queries to `public.users` only return the caller's own row (keeping `email` and `phone` private).
  - Active co-members in shared flats read non-sensitive profile fields (`id`, `full_name`, `avatar_url`, `upi_id`) through the restricted `public.flat_member_profiles` view (`GRANT SELECT ... TO authenticated`, `REVOKE ALL ... FROM PUBLIC, anon`). `email` and `phone` are never exposed to co-members.
- **Last Active OWNER Protection**:
  - `trg_flat_members_protect_last_owner` (`public.prevent_last_owner_removal()`, `SECURITY DEFINER`) serializes on the parent `flats` row (`FOR UPDATE`) and rejects any `UPDATE` or `DELETE` that would leave an `ACTIVE` flat with zero `ACTIVE` `OWNER`s. Ownership transfer works safely by promoting a second `OWNER` first before the original `OWNER` demotes or leaves; `ARCHIVED` flats are exempt if archived first.
- **Invitation Security (Design Decision / Future Phase 2)**:
  - `flats.invite_code_hash` stores only a cryptographic hash of the invite code; raw invite codes are never stored in the database and no publicly readable `invite_code` column is exposed.
  - Future Phase 2 join flow will accept the raw invite code over an authenticated RPC (`SECURITY DEFINER`), hash it server-side, match against `flats.invite_code_hash`, and insert the `flat_members` row atomically.
- **Least Privilege**:
  - Flutter ships only with `SUPABASE_URL` and `SUPABASE_ANON_KEY`.
  - `SUPABASE_SERVICE_ROLE_KEY` is **never** bundled in the mobile app.

---

## 3. Sensitive Data & Credential Hygiene

FlatMaates must **never** collect, log, or store:
- UPI PINs, OTPs, bank passwords, or card CVVs.
- Plaintext flat invite codes (stored as `invite_code_hash`).

Local sensitive preferences or tokens use `FlutterSecureStorageService`. Raw SMS/notification text (future phase) stays strictly on-device.

---

## 4. Auditability & Verification

- `audit_logs` is append-only: `UPDATE` and `DELETE` are omitted from RLS and blocked by database triggers (`prevent_audit_log_mutation()`).
- RLS tenant isolation, role authority, IDOR, immutable-field, and `anon` checks are codified in `supabase/tests/rls_security_test.sql`.
- **Phase 2 RPC Security & Invite Hardening (`008`–`012`)**:
  - `create_flat`, `create_flat_invite`, `revoke_flat_invite`, `join_flat_with_invite`, `change_member_role`, `transfer_flat_ownership`, `leave_flat`, `remove_member`, and `set_member_presence` are `SECURITY DEFINER` RPCs with explicit `search_path`, `REVOKE ALL FROM PUBLIC`, `GRANT EXECUTE TO authenticated`, internal `auth.uid()` / role / active-flat checks, and append-only `audit_logs` entries.
  - `flat_invites` stores only SHA-256 `code_hash` (never plaintext); `code_hash` is excluded via column-level `GRANT SELECT` so clients can never read it.
  - `invite_join_attempts` enforces server-side brute-force lockout (5 failed attempts in 15 minutes → 15-minute lockout).
  - Phase 2 SQL security assertions are codified in `supabase/tests/phase2_security_test.sql`.
- **Phase 3.7 Immutable Ledger Entries (`021_ledger_entries.sql`)**:
  - `public.ledger_entries` grants `SELECT` only to `authenticated` (no direct `INSERT`, `UPDATE`, or `DELETE`); RLS enforces `is_flat_member(flat_id, auth.uid())`.
  - `create_ledger_entries_from_expense(p_expense_id)` (`SECURITY DEFINER`, `SET search_path = pg_catalog, public`, `REVOKE ALL FROM PUBLIC`, `GRANT EXECUTE TO authenticated`) is the sole creation path, enforcing `OWNER`/`ADMIN` role, `ACTIVE` flat/members/payer, exact split sum, one-time idempotency, zero-sum verification (`SUM(CREDIT) = SUM(DEBIT)`), and `LEDGER_ENTRIES_CREATED` audit logging.
  - `trg_ledger_entries_immutable` blocks any `UPDATE` or `DELETE` as defense-in-depth.
- **Phase 4.1 Derived Member Balances (`022_member_balances.sql`)**:
  - `public.member_balances` is a read-only PostgreSQL `VIEW` configured with `security_invoker = true` so underlying `flat_members` and `ledger_entries` RLS policies enforce strict tenant isolation.
  - Only `SELECT` is granted to `authenticated` (`anon` has no access; no `INSERT`/`UPDATE`/`DELETE`).
- **Phase 11 Atomic Equal-Split RPCs & App Lock (`038`–`039`, `AppLockGate`)**:
  - `create_manual_expense_equal_split`, `approve_detected_expense_equal_split`, and `mark_bill_instance_paid_with_expense` are `SECURITY DEFINER` with `SET search_path = public, pg_temp`, enforcing active flat membership, integer paise remainder distribution, zero-sum immutable `ledger_entries`, and `audit_logs`.
  - `AppLockGate` protects opened/resumed sessions via Android `BiometricPrompt` / device credentials (`local_auth`) without storing biometrics or secrets.
  - `flatRealtimeSyncProvider` uses `supabase_realtime` only as an invalidation trigger — clients never compute or trust balances from realtime payloads.
- **Phase 12 Biometric Lifecycle & OAuth Hardening**:
  - `AppLockGate` guards against `BiometricPrompt` lifecycle pause/resume re-locking while maintaining immediate lock-state reset on sign-out.
  - `SupabaseAuthRepository._mapUser()` safely maps OAuth `name` metadata without altering `auth.uid()`-based RLS.
