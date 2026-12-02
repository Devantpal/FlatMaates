# FlatMaates v1.0.0 (Build 1) — Release Notes

## Highlights
- **Flat Dashboard Home**: Immediate overview of your active flat, members, current/last/average monthly shared expenses, pending approvals, shared balance, personal ledger summary, quick actions, 6-month trend chart, and recent activity.
- **Shared & Personal Accounting Separation**: Strict domain isolation between shared flat expenses/settlements and private personal transactions/repayments.
- **Monthly Statements & Scheduled Reminders**: Server-authoritative monthly closing, PDF statement generation, and `pg_cron` scheduled reminder automation.
- **On-Device Notification Detection Foundation**: Local-only Android `NotificationListenerService` candidate capture with user-controlled toggle and review queue (`DETECTED` / `IGNORED` / `REVIEWED`).
- **Production Release Hardening**: Production `EnvConfig` guardrails, V2 release signing, `allowBackup="false"`, `usesCleartextTraffic="false"`, and logout cache isolation.
- **Phase 11 — Financial UX, Real-Time Sync, Utilities & App Lock**:
  - Semantic financial color system (`FinancialColors`: debit/owed = green, credit/owed-by-you = red, warning, neutral).
  - Real-time Supabase Postgres change subscriptions (`flatRealtimeSyncProvider`) scoped by user + active `flatId` with debounced provider invalidation.
  - Direct manual equal-split expense entry (`CreateExpenseScreen` → `create_manual_expense_equal_split` RPC) bypassing approval queues.
  - Utilities & recurring bills management (`UtilitiesScreen` + `mark_bill_instance_paid_with_expense` atomic RPC + due/overdue reminders on dashboard).
  - Detected payment review & approval (`DetectedCandidatesScreen` → `approve_detected_expense_equal_split` RPC).
  - Biometric / device credential App Lock (`AppLockGate` + `local_auth`) and unified grouped `SettingsScreen`.
- **Phase 12 — Play Store Readiness & Final Release Gate**:
  - Biometric App Lock lifecycle hardening (`BiometricPrompt` pause/resume guard), Google OAuth profile name fallback, explicit local-only Notification Detection disclosure, Play Store Data Safety & Privacy Policy documentation, and 26/26 SQL security & E2E verification.

## Known Deferred Items
- **Google Sign-In**: `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED` (email/password authentication is active).
