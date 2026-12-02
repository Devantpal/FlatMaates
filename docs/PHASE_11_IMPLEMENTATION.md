# FlatMaates — Phase 11 Implementation Summary

## Scope & Architecture
Phase 11 transforms FlatMaates into an intuitive, real-time roommate finance application while preserving the verified PostgreSQL RLS + integer paise accounting model.

## Backend & Migrations
- **`038_atomic_expense_and_bill_rpcs.sql`**:
  - `create_manual_expense_equal_split`: Atomic manual expense creation (no approval queue) with deterministic integer paise equal splitting (`base = amount / n`, `rem = amount % n`), zero-sum ledger posting (`1 CREDIT` + `N DEBIT`s), and audit log.
  - `approve_detected_expense_equal_split`: Atomic approval of local notification-detected candidates, creating an `APPROVED` draft + official expense + equal splits + ledger entries.
  - `mark_bill_instance_paid_with_expense`: Atomic, idempotent utility bill payment marking `bill_instances` `PAID` and creating the single official equal-split expense.
- **`039_dashboard_v2_and_realtime.sql`**:
  - Enhanced `get_flat_dashboard_summary(p_flat_id)` with `caller_paid_this_month_paise`, `caller_share_this_month_paise`, `pending_bills_count`, `overdue_bills_count`, and `due_bills_preview`.
  - Enabled `supabase_realtime` publication for `expenses`, `expense_splits`, `ledger_entries`, `settlements`, `personal_transactions`, `personal_repayments`, `bill_instances`, `recurring_bills`, `notifications`, and `expense_drafts`.

## Flutter Features & UX
- **Semantic Color System**: `FinancialColors` (`debit = GREEN`, `credit = RED`), always paired with icons/text.
- **Realtime Sync**: `flatRealtimeSyncProvider(flatId)` subscribes per authenticated user + active flat, debounces changes, and invalidates authoritative Riverpod providers without trusting raw payloads.
- **Simple Expense Creation**: `CreateExpenseScreen` (`/flats/:flatId/expenses/new`) with live share preview and server-authoritative equal split.
- **Utilities**: `UtilitiesScreen` (`/flats/:flatId/utilities`) supporting Rent, Electricity, Water, WiFi, Gas, equal per-member share preview, and one-tap `Mark Paid`.
- **Detected Payment Review**: `DetectedCandidatesScreen` supports `Review` → `Approve Expense` when a `flatId` is active.
- **Biometric App Lock**: `LocalAuthBiometricLockService` + `AppLockGate` (`local_auth`) with `FlutterFragmentActivity` in `MainActivity.kt` and per-user preferences in `SecureStorageService`.
- **Grouped Settings**: `SettingsScreen` (`/settings`) grouping Account, Security, Flat, Notifications, Detection, and Data & Privacy.

## Known Limitations
- **Google Sign-In**: `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED` (email/password active).
