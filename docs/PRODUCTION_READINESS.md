# FlatMaates — Production Readiness & Android Release Hardening Report

## 1. Architecture
- **Client**: Flutter + Dart, Riverpod state management, `go_router` navigation, Drift/SQLite local cache (`schemaVersion: 19`).
- **Backend**: Supabase Auth + Supabase PostgreSQL + Row-Level Security (RLS) + PostgreSQL RPCs + `pg_cron` scheduled automation.
- **Accounting**: Integer paise accounting (`int`), immutable ledger entries, server-authoritative financial mutations.
- **Notification Detection (Phase 9.1)**: Android `NotificationListenerService` (`FlatMaatesNotificationListenerService`) + local SQLite buffer (`NotificationCandidateStore`) + Drift `DetectedNotificationCandidates`.
- **Pipeline Principle**: `Detect → Review → Approve → Calculate → Settle → Report`.

---

## 2. Authentication
- **Current authentication**: Supabase email/password.
- **Google Sign-In**: **DEFERRED** (`DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`).
  - Reason: Google Cloud OAuth configuration is currently unavailable.
  - Firebase Authentication: **NOT USED**.
  - Supabase OAuth Server: **NOT USED for application login**.
  - Flutter UI (`Continue with Google`) and Android OAuth deep-link callback (`com.flatmaates.flatmaates://login-callback`) are implemented and map provider-disabled errors cleanly.
- **Hardening**:
  - Client-side validation for email, password strength, and confirmation.
  - Server-authoritative session state via `Supabase.instance.client.auth.onAuthStateChange`.
  - Human-readable mapping for invalid credentials, unverified email, 429 rate limits, timeouts, and network errors.

---

## 3. Authorization & RLS
- `go_router` enforces authentication on all protected routes (`/`, `/flats`, `/flats/:flatId/...`, `/notifications`, `/detection/settings`, `/detection/candidates`, `/personal-ledger`, `/settlements`, `/balances`, `/statements`).
- Unauthenticated deep links or `/login-callback` redirects resolve to `/login`.
- Final authorization boundary is PostgreSQL RLS and `SECURITY DEFINER` RPC membership/role checks (`OWNER` / `MEMBER`).

---

## 4. Financial Integrity
- All amounts stored and calculated in integer paise (`int`).
- Financial mutations remain server-authoritative via Supabase RPCs; no client-side optimistic ledger writes.
- Notification detection does not parse payments, create expenses, or mutate financial tables.

---

## 5. Notification Detection & Privacy
- `FlatMaatesNotificationListenerService` captures bounded notification metadata locally on a background executor.
- Raw notification content is **never** sent to Supabase, `audit_logs`, `notifications`, analytics, or remote logs.
- No SMS permissions (`READ_SMS` / `RECEIVE_SMS`) are requested.
- `AppLogger` uses `dart:developer` and never logs credentials, tokens, or raw notification text.

---

## 6. Android Security & Release Signing
- `AndroidManifest.xml`:
  - Declares `android.permission.INTERNET` for release builds.
  - Sets `android:allowBackup="false"` to prevent Auto Backup of local financial SQLite databases.
  - Sets `android:usesCleartextTraffic="false"` to block unencrypted HTTP traffic.
  - Declares `FlatMaatesNotificationListenerService` with `BIND_NOTIFICATION_LISTENER_SERVICE`.
- `build.gradle.kts`:
  - Supports `android/key.properties` for release keystore signing without hardcoding developer paths or secrets.
  - `.gitignore` excludes `.env`, `.env.*`, `env.*.json`, `*.jks`, `*.keystore`, `key.properties`, `google-services.json`, and `service-account*.json`.

---

## 7. Environment, Offline Behavior & Error Handling
- `EnvConfig` (`lib/core/constants/app_environment.dart`) loads `APP_ENV`, `SUPABASE_URL`, and `SUPABASE_ANON_KEY` via `--dart-define`.
- Production builds (`APP_ENV=production`) reject empty, non-HTTPS, or `localhost` / `127.0.0.1` / `10.0.2.2` URLs.
- `AppDatabase.clearUserCaches()` clears all user-scoped Drift cache tables and `SyncOutbox` on sign-out to prevent cross-account local cache leakage.
- `DefaultNetworkInfo` performs a bounded DNS reachability check (`2s` timeout).
- `SupabaseErrorMapper` maps `SocketException`, `TimeoutException`, `AuthException`, and `PostgrestException` (`401`, `403`/`42501`, `404`/`PGRST116`, `409`/`23505`, `429`, `500`/`502`/`503`) to human-readable `AppFailure`s.

---

## 8. Testing & Verification Status
- `dart analyze`: `0 issues`.
- `flutter test --no-pub`: `149/149` passed.
- **Remote PostgreSQL SQL Security & E2E Suites**: `26/26 PASS` against `qhffrpqgsjvvqjetfenc` (including `phase11_accounting_and_utilities_test.sql`, `phase12_google_and_realtime_qa_test.sql`, and all prior domain security & E2E suites).
- **Migrations**: `001`–`039` applied remotely.
- **Release Signing**: Production upload keystore provisioned outside repo (`~/.android/flatmaates-release.jks`), `android/key.properties` git-ignored, `android/app/build.gradle.kts` enforces release signing (no silent debug fallback for release tasks), `app-release.apk` (`68.2MB`, SHA-256 `D43D3B115BE2779FEF46C4A39F12C218D4FC5B8B4120E6612189420A29ECF870`) & `app-release.aab` (`65.5MB`, SHA-256 `9CE0FB9F67A6D38A57EEE0C1FE4F530AB706A3B7C1D5388A992A2020E7FBECBE`) verified V2-signed (`CN=FlatMaates`).
- **Physical Device QA (`Moto G85 5G`, `ZA222M6CCT`, Android 16 / API 36, Release APK)**:
  - Startup, logo, Login, invalid credentials error, valid QA sign-in (`qa.user.a@flatmaates.test`), cold-start session restoration, logout redirect: **PASS**.
  - Account switching (`qa.user.a` → logout → `qa.user.b` `My Flats` shows `No flats yet`): **PASS** (`AppDatabase.clearUserCaches()`).
  - Offline mode (Airplane mode ON → server mutation returns controlled offline error, no false success): **PASS**.
  - Notification Detection UI QA (`DISABLED` → Android Settings → `ENABLED` → Capture ON → `DETECTED` → `Ignore` (`IGNORED`) → Capture OFF suppressed → Capture ON → `Mark Reviewed` (`REVIEWED`)): **PASS**.
  - Financial & Personal UI on device: `QA_Flat_92` creation, invite generation, `QA User B` joining via invite code, `Personal Ledger` transaction (`₹100.00` recorded), `Balances & Reconciliation` (`₹0.00` shared balances — confirming shared/personal isolation), and `Monthly Statements` verified on device; full multi-step expense/split/settlement/repayment E2E verified via remote SQL (`phase7_end_to_end_financial_test.sql`).
  - Logcat crash/ANR check: 0 `AndroidRuntime:E`, `FATAL EXCEPTION`, or `ANR`.
- **Deferred Features**:
  - **Google Sign-In**: `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`.
  - **Firebase Authentication**: NOT USED.
  - **Supabase OAuth Server**: NOT USED for application login.

---

## 9. Production Deployment Checklist
1. Provision production upload keystore and `android/key.properties` (never commit).
2. Build release AAB/APK with `--dart-define=APP_ENV=production --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
3. Run all 12 remote PostgreSQL security/E2E SQL suites against target environment.
4. Complete authenticated physical-device smoke test (login, flat/expense/settlement/statement, `/detection/settings`, `/detection/candidates`).
5. (Optional future phase) Configure Google Cloud OAuth & Supabase Google provider when ready to enable Google Sign-In.
