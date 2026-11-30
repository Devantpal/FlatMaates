# Database Architecture — FlatMaates (PostgreSQL + Drift)

> **Status**: Phase 1–3 & Phase 4.1 (`001_extensions.sql` – `022_member_balances.sql`) implemented and pushed remotely. Settlements and monthly statements (`settlements`, `monthly_statements`, `statement_deliveries`) are planned for Phase 4.2+.

### Phase 3–4.1 Accounting & Derived Balance Flow
```text
Official Expense (public.expenses)
    ↓
Expense Splits (public.expense_splits)
    ↓
Immutable Ledger Entries (public.ledger_entries)
    ↓
Member Balances VIEW (public.member_balances)
    ↓
Settlement (Phase 4.2+)
```
- `public.member_balances` is a **derived read-only PostgreSQL VIEW** (`WITH (security_invoker = true)`); the immutable `ledger_entries` table remains the financial source of truth.
- Formula: `balance_paise = SUM(CREDIT) - SUM(DEBIT)`.
- Invariant: `SUM(all member balances in a flat) = 0` (`SUM(CREDIT) = SUM(DEBIT)`).

PostgreSQL (hosted on Supabase) is the **authoritative source of truth**. SQLite (Drift) acts as an offline cache, local working store, and outbox queue (`sync_outbox`).

---

## 1. Implemented Phase 1 PostgreSQL Schema

### `001_extensions.sql`
- Enables `pgcrypto` for UUID generation (`gen_random_uuid()`).
- Defines `public.set_updated_at()` trigger function for UTC `timestamptz` maintenance.

### `002_users.sql` (`public.users`)
- `id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE RESTRICT`
- `full_name text NOT NULL CHECK (char_length(trim(full_name)) >= 2)`
- `email text UNIQUE`, `phone text UNIQUE`, `avatar_url text`, `upi_id text`
- `created_at`, `updated_at` (`timestamptz`)
- Trigger `on_auth_user_created` (`public.handle_new_auth_user()`, `SECURITY DEFINER`, `SET search_path = public, auth, pg_temp`, `REVOKE ALL ... FROM PUBLIC`) automatically provisions `public.users` from `auth.users` on registration, falling back to `'FlatMaates User'` if both `full_name` metadata and email prefix are shorter than 2 characters. If profile provisioning fails, the transaction aborts and `auth.users` signup is rolled back (no orphaned auth user).

### `003_flats.sql` (`public.flats`)
- `status public.flat_status` (`ACTIVE`, `ARCHIVED`)
- `id uuid PRIMARY KEY DEFAULT gen_random_uuid()`
- `name text NOT NULL CHECK (char_length(trim(name)) >= 2)`
- `invite_code_hash text UNIQUE` (stores hashed invite code, never plaintext)
- `created_by uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT`
- Trigger `trg_flats_immutable_fields` prevents mutating `created_by` after creation.

### `004_flat_members.sql` (`public.flat_members`)
- `role public.flat_role` (`OWNER`, `ADMIN`, `MEMBER`)
- `status public.membership_status` (`ACTIVE`, `LEFT`) — membership lifecycle only; temporary absence is modeled in `member_presence`.
- `joined_at`, `left_at` (`timestamptz`) with `CHECK (left_at IS NULL OR left_at >= joined_at)` and status consistency check.
- Partial unique index `uq_flat_members_active` on `(flat_id, user_id) WHERE status = 'ACTIVE'`.
- Indexes: `idx_flat_members_flat_id`, `idx_flat_members_user_id`, `idx_flat_members_flat_user_status`.
- Trigger `trg_flat_members_immutable_fields` prevents mutating `flat_id`, `user_id`, or `joined_at`.
- Trigger `trg_flat_members_protect_last_owner` (`public.prevent_last_owner_removal()`, `SECURITY DEFINER`) locks the parent `flats` row and blocks demoting, leaving, or deleting the last `ACTIVE` `OWNER` of an `ACTIVE` flat (while permitting ownership handoff when 2+ `ACTIVE` `OWNER`s exist, or leaving an `ARCHIVED` flat).

### `005_member_presence.sql` (`public.member_presence`)
- `status public.presence_status` (`ACTIVE`, `AWAY`, `LEFT`)
- `flat_member_id uuid NOT NULL REFERENCES public.flat_members(id) ON DELETE RESTRICT`
- `start_date date NOT NULL`, `end_date date`, `reason text`
- Constraint `chk_member_presence_date_range`: `CHECK (end_date IS NULL OR end_date >= start_date)`.
- Indexes: `idx_member_presence_member_id`, `idx_member_presence_dates (start_date, end_date)`.
- Trigger `trg_member_presence_immutable_fields` prevents mutating `flat_member_id`.

### Foreign Key `ON DELETE RESTRICT` Operational Behavior
All Phase 1 foreign keys (`users.id -> auth.users.id`, `flats.created_by -> users.id`, `flat_members.flat_id -> flats.id`, `flat_members.user_id -> users.id`, `member_presence.flat_member_id -> flat_members.id`, `audit_logs.flat_id -> flats.id`, `audit_logs.actor_user_id -> users.id`) use `ON DELETE RESTRICT`. Hard-deleting a user, flat, or membership with dependent rows is intentionally blocked to preserve financial and audit history; lifecycle transitions use `flat_status = 'ARCHIVED'` and `membership_status = 'LEFT'`. Deleting an `auth.users` account in Supabase Auth requires an explicit account-deletion/anonymization workflow rather than cascading hard deletes.

### `006_audit_logs.sql` (`public.audit_logs`)
- `id uuid PRIMARY KEY`, `flat_id uuid REFERENCES public.flats(id) ON DELETE RESTRICT`, `actor_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT`
- `action text NOT NULL`, `entity_type text NOT NULL`, `entity_id uuid NOT NULL`, `before_data jsonb`, `after_data jsonb`, `created_at timestamptz NOT NULL DEFAULT now()`
- Indexes: `idx_audit_logs_flat_created (flat_id, created_at DESC)`, `idx_audit_logs_actor_user (actor_user_id)`.
- Triggers `trg_audit_logs_no_update` and `trg_audit_logs_no_delete` enforce append-only immutability at the database level.

---

## 2. Planned Future Tables (Phases 3–4)

`recurring_bills`, `bill_instances`, `payment_events`, `expense_drafts`, `expenses`, `expense_splits`, `ledger_entries`, `settlements`, `monthly_statements`, `statement_deliveries`. All monetary columns will use `BIGINT NOT NULL` (`paise`).

---

## 3. Local Drift Schema (Phase 0)

Implemented in `lib/data/local/database.dart`:
- `sync_outbox`: `id`, `operation`, `entity`, `entity_id`, `payload`, `status`, `retry_count`, `created_at`.
