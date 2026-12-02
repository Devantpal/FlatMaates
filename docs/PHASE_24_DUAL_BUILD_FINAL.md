# FlatMaates — Phase 24: Dual Build Architecture Final Report

## Final Status
**`PASS — DUAL BUILD VERIFIED`**

---

## 1. Dual Flavor Architecture

Single Flutter codebase and single Supabase backend (`qhffrpqgsjvvqjetfenc`) supporting two release-signed Android variants via Android product flavors (`build.gradle.kts`) and compile-time `BuildVariant` (`lib/core/constants/build_variant.dart`):

| Variant | Gradle Flavor | Application ID | Display Name | Version | Notification Listener |
|---|---|---|---|---|---|
| **Production** (Play Store) | `production` | `com.flatmaates.flatmaates` | `FlatMaates` | `1.0.0+2` | **ENABLED** (`BUILD_VARIANT=production`) |
| **Testing** (QA / Beta) | `qa` (note: Gradle forbids flavor names starting with `test`) | `com.flatmaates.flatmaates.test` | `FlatMaates Test` | `1.0.0+2` | **ABSENT** (`BUILD_VARIANT=testing`) |

---

## 2. Merged Manifest & Native Isolation Verification

- **Production Merged Manifest** (`build/app/intermediates/merged_manifests/productionRelease/processProductionReleaseManifest/AndroidManifest.xml`):
  - `BIND_NOTIFICATION_LISTENER_SERVICE`: **Present** (`FlatMaatesNotificationListenerService` declared in `android/app/src/production/AndroidManifest.xml`).
  - `INTERNET`: Present; `allowBackup="false"`; `usesCleartextTraffic="false"`.
- **Testing Merged Manifest** (`build/app/intermediates/merged_manifests/qaRelease/processQaReleaseManifest/AndroidManifest.xml`):
  - `BIND_NOTIFICATION_LISTENER_SERVICE`: **Absent** (`QA_HAS_LISTENER=False`).
  - `FlatMaatesNotificationListenerService`: **Absent** (`QA_HAS_SERVICE=False`).
  - `INTERNET`: Present; `allowBackup="false"`; `usesCleartextTraffic="false"`.
- **Native Platform Channel (`MainActivity.kt`)**:
  - Uses `BuildConfig.ENABLE_NOTIFICATION_LISTENER` (`true` in `production`, `false` in `qa`). When `false`, `getPermissionStatus` returns `"NOT_AVAILABLE"`, `isDetectionEnabled` returns `false`, `drainPendingCandidates` returns `[]`, and no `BroadcastReceiver` is registered.
- **Flutter `DetectionCapability` & UI**:
  - Centralized `DetectionCapability.forVariant(BuildVariant)` in [build_variant.dart](file:///p:/Project%2010_FlatMaates/lib/core/constants/build_variant.dart).
  - `DetectedCandidatesScreen` and `NotificationDetectionSettingsScreen` display `"Payment detection is unavailable in this Test build. The production FlatMaates app uses Android Notification Listener to detect supported payment notifications locally on the device."` in the testing variant.
  - `SettingsScreen` displays a subtle `TEST BUILD` badge in the testing variant only.

---

## 3. Verification Results

- **Flutter Analyze (`flutter analyze --no-fatal-infos`)**: **0 errors, 0 warnings**
- **Flutter Tests (`flutter test`)**: **196 / 196 PASS** (including `test/phase24_dual_build_test.dart`)
- **Remote Supabase SQL Suites (`supabase/tests/*.sql` on `qhffrpqgsjvvqjetfenc`)**: **29 / 29 PASS**
- **Security & Secret Scan** (`lib/`, `android/app/src/`, `supabase/functions/`): **0** secrets, **0** `localhost` / cleartext `http://` URLs
- **Release Signing**: `Owner: CN=FlatMaates, OU=Mobile, O=FlatMaates, L=Bengaluru, ST=KA, C=IN` (valid `2026-11-30` to `2054-04-17`)

### Build Artifacts & SHA-256 Hashes
- **`FlatMaates-production.apk`** (`build/app/outputs/flutter-apk/FlatMaates-production.apk`, `69.7 MB`):
  - SHA-256: `BC21366308257C32975AA862A53DAB7EC4E466710007C84E355B170ED938AF49`
- **`FlatMaates-production.aab`** (`build/app/outputs/bundle/productionRelease/FlatMaates-production.aab`, `66.8 MB`, Google Play Store artifact):
  - SHA-256: `F2F11B9DA4E964CC91A0408A11480037972650BE6888BC81C8CB9A78396F74C3`
- **`FlatMaates-testing.apk`** (`build/app/outputs/flutter-apk/FlatMaates-testing.apk`, `69.7 MB`, QA distribution only):
  - SHA-256: `FA92CB37F4B7856BBF0ED4AE7C6CE54C4B08418724FE96613D2B127B6814F4BF`

### Moto G85 5G (`ZA222M6CCT`, Android 16 / API 36) Dual-Install QA
- Installed **both** `FlatMaates-production.apk` (`com.flatmaates.flatmaates`) and `FlatMaates-testing.apk` (`com.flatmaates.flatmaates.test`) simultaneously.
- Verified `com.flatmaates.flatmaates.test` launches cleanly to the Supabase Login screen (`FlatMaates Test`), and `com.flatmaates.flatmaates` launches cleanly with automatic `BiometricPrompt`.

---

## 4. Limitations & Scope Notes
- `FlatMaates-production.aab` is the **only** artifact intended for Google Play Console.
- `FlatMaates-testing.apk` does not include `NotificationListenerService` and cannot detect UPI/bank notifications.
- Google OAuth remains DEFERRED.
