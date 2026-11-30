# FlatMaates v1.0.0 (Build 1) — Release Notes

## Highlights
- **Flat Dashboard Home**: Immediate overview of your active flat, members, current/last/average monthly shared expenses, pending approvals, shared balance, personal ledger summary, quick actions, 6-month trend chart, and recent activity.
- **Shared & Personal Accounting Separation**: Strict domain isolation between shared flat expenses/settlements and private personal transactions/repayments.
- **Monthly Statements & Scheduled Reminders**: Server-authoritative monthly closing, PDF statement generation, and `pg_cron` scheduled reminder automation.
- **On-Device Notification Detection Foundation**: Local-only Android `NotificationListenerService` candidate capture with user-controlled toggle and review queue (`DETECTED` / `IGNORED` / `REVIEWED`).
- **Production Release Hardening**: Production `EnvConfig` guardrails, V2 release signing, `allowBackup="false"`, `usesCleartextTraffic="false"`, and logout cache isolation.

## Known Deferred Items
- **Google Sign-In**: `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED` (email/password authentication is active).
