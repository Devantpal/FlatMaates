# Phase 12 Implementation — Google Auth, Play Store Readiness & Final Release Gate

## 1. Summary
Phase 12 prepares FlatMaates `1.0.0+1` (`com.flatmaates.flatmaates`) for Google Play Store distribution while preserving the existing Supabase Auth + PostgreSQL RLS + integer-paise financial architecture.

## 2. Implemented Changes
- **Google OAuth Hardening**:
  - Updated `SupabaseAuthRepository._mapUser()` (`lib/features/auth/data/supabase_auth_repository.dart`) to fall back to `userMetadata['name']` when `full_name` is absent for Google OAuth profiles.
  - Verified `com.flatmaates.flatmaates://login-callback` Android intent-filter and `LoginScreen` Google Sign-In integration.
  - External Google Cloud OAuth Client IDs and Supabase Google provider activation remain `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED` (no Google Cloud CLI/credentials present in this environment); documented exact fingerprints and setup steps in `docs/GOOGLE_AUTH_SETUP.md`.
- **Biometric App Lock Lifecycle Hardening**:
  - Updated `AppLockGate.didChangeAppLifecycleState()` (`lib/core/security/app_lock_gate.dart`) to skip re-locking during `BiometricPrompt` pause/resume transitions (`isAuthenticating == true`), while keeping immediate state reset on sign-out and background lock when enabled.
- **Notification Access Disclosure**:
  - Updated `NotificationDetectionSettingsScreen` (`lib/features/expense_detection/presentation/notification_detection_settings_screen.dart`) with explicit disclosure stating that selected device notifications are read locally on-device, raw notification content is never uploaded to the server, and detection can be disabled anytime in Settings.
- **Google OAuth & Multi-Account Realtime SQL QA**:
  - Added `supabase/tests/phase12_google_and_realtime_qa_test.sql` verifying Google OAuth `auth.users` → `public.users` provisioning, ₹1,000 manual equal split across 4 members (`₹250` each), ₹2,000 Electricity utility split (`₹500` each), ₹500 personal transaction isolation, cross-flat RLS blocking, and `supabase_realtime` publication coverage.

## 3. Verification Baseline
- `dart analyze`: `0 issues`
- `flutter test --no-pub`: `149/149` passed
- Remote SQL security & E2E suites: `26/26 PASS`
- Release APK (`app-release.apk`, `68.2MB`, V2-signed): SHA-256 `D43D3B115BE2779FEF46C4A39F12C218D4FC5B8B4120E6612189420A29ECF870`
- Release AAB (`app-release.aab`, `65.5MB`, V2-signed): SHA-256 `9CE0FB9F67A6D38A57EEE0C1FE4F530AB706A3B7C1D5388A992A2020E7FBECBE`
- Moto G85 (`ZA222M6CCT`, Android 16 / API 36): Clean install & live UI/logcat verification (`CRASH_ANR_COUNT: 0`).
