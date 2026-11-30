# FlatMaates — Production Release Checklist (v1.0.0+1)

## Release Metadata
- **Application ID**: `com.flatmaates.flatmaates`
- **Version Name**: `1.0.0`
- **Version Code**: `1`
- **Release APK**: `build/app/outputs/flutter-apk/app-release.apk` (`69,993,601` bytes)
  - SHA-256: `B60D30DFB93E074CA611F0AC85344896A88ED0027590DC0F263F8CE6D7D4E6A2`
- **Release AAB**: `build/app/outputs/bundle/release/app-release.aab` (`67,213,701` bytes)
  - SHA-256: `67E38C6F1421CCBCAB8C8E93F018AD8AB64FD535B7FDB0B2984A7435AAC53F58`
- **Signing**: V2 Release Signed (`CN=FlatMaates, OU=Mobile, O=FlatMaates, L=Bengaluru, ST=KA, C=IN`) via `android/key.properties` (git-ignored).
- **Supabase Project Ref**: `qhffrpqgsjvvqjetfenc`
- **Supabase Migration Revision**: `037` (`001_extensions.sql` through `037_flat_dashboard_summary.sql`)

## Pre-Release Verification Gate
- [x] `dart analyze`: `0 issues`
- [x] `flutter test --no-pub`: `144/144` passed
- [x] Remote PostgreSQL SQL security/E2E suites (`supabase/tests/*.sql`): `24/24 PASS`
- [x] Release APK & AAB built with `--dart-define=APP_ENV=production`
- [x] Production `EnvConfig` enforces HTTPS and rejects `localhost`/`127.0.0.1`/`10.0.2.2`
- [x] `android:allowBackup="false"` and `android:usesCleartextTraffic="false"` verified
- [x] `android/key.properties` and keystore excluded from Git
- [x] Clean-install & live dashboard QA verified on Moto G85 5G (`ZA222M6CCT`, Android 16 / API 36)
- [x] Zero `AndroidRuntime:E`, `FATAL EXCEPTION`, or `ANR` in `logcat`
- [x] Google Sign-In explicitly documented as `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`

## Play Store Data Safety Draft Inventory
- **Authentication & Account Info**: Email address, display name, and Supabase Auth user ID (collected for account creation, authentication, and flat membership; encrypted in transit via HTTPS).
- **Financial & Flat Records**: Shared flat expenses, splits, balances, settlements, personal transactions, personal repayments, and monthly statements stored in Supabase PostgreSQL with RLS and cached locally in Drift/SQLite (user+flat scoped, cleared on sign-out).
- **Notification Detection (`NotificationListenerService`)**:
  - Strictly on-device (`NotificationCandidateStore` + Drift `DetectedNotificationCandidates`).
  - Raw notification titles and text are **never** uploaded to Supabase, analytics, or remote logs.
  - No SMS permissions (`READ_SMS` / `RECEIVE_SMS`) are requested.
- **Email Delivery (Resend)**: Used server-side via Supabase Edge/RPC delivery only for monthly statement delivery when triggered.
- **Data Deletion & Retention**: Users can sign out (clearing local Drift caches); server-side account deletion is handled via Supabase Auth admin/user lifecycle.
