# FlatMaates — Payment Detection, User Profile & Statement Delivery Report

## Scope & Status Summary

- **Google Authentication**: Intentionally **DEFERRED** (Email/Password remains **ACTIVE**).
- **UI Design**: Preserved existing Google AI Studio UI system (`lib/core/theme/`, `lib/shared/widgets/`).
- **Architecture**: Preserved Supabase PostgreSQL + RLS + Riverpod + Drift architecture.

---

## Objective 1 — UPI / Payment Notification Detection

### Root Causes Identified
1. **Android Notification Access**: `FlatMaatesNotificationListenerService` was not enabled in `enabled_notification_listeners` on Moto G85 5G (`ZA222M6CCT`), and `DetectedCandidatesScreen` showed a static `"Integration-Ready Sample Feed"` banner instead of an actionable permission status banner.
2. **Notification Payload Extraction**: `FlatMaatesNotificationListenerService.kt` did not extract `EXTRA_TEXT_LINES` (InboxStyle), `EXTRA_SUB_TEXT`, or `EXTRA_SUMMARY_TEXT`, did not skip `FLAG_GROUP_SUMMARY`, and did not notify Flutter when a new candidate was buffered while the app was active.
3. **Listener Rebind & Lifecycle Refresh**: `MainActivity.kt` did not call `NotificationListenerService.requestRebind(...)` when permission was enabled, and `DetectedCandidatesScreen` / `NotificationDetectionSettingsScreen` did not refresh on `AppLifecycleState.resumed`.
4. **Local Payment Parsing & Prefill**: `DetectedCandidatesScreen` did not parse structured payment fields or prefill `CreateExpenseScreen` / `CreatePersonalTransactionScreen`.

### Changes Implemented
- [FlatMaatesNotificationListenerService.kt](file:///p:/Project%2010_FlatMaates/android/app/src/main/kotlin/com/flatmaates/flatmaates/FlatMaatesNotificationListenerService.kt):
  - Skips `FLAG_GROUP_SUMMARY` and self-package notifications.
  - Extracts `EXTRA_TITLE` / `EXTRA_TITLE_BIG`, `EXTRA_BIG_TEXT`, `EXTRA_TEXT`, `EXTRA_TEXT_LINES`, `EXTRA_SUMMARY_TEXT`, and `EXTRA_SUB_TEXT`.
  - Captures known UPI/banking/SMS apps (Google Pay, PhonePe, Paytm, BHIM, Amazon Pay, CRED, Axis, SBI, HDFC, ICICI, Kotak, WhatsApp, Messages) and payment-signal notifications locally without network uploads.
  - Broadcasts `com.flatmaates.flatmaates.CANDIDATE_DETECTED` locally when a new candidate is buffered.
- [MainActivity.kt](file:///p:/Project%2010_FlatMaates/android/app/src/main/kotlin/com/flatmaates/flatmaates/MainActivity.kt):
  - Calls `NotificationListenerService.requestRebind(...)` on Android N+ when permission is enabled.
  - Registers a non-exported `BroadcastReceiver` to invoke `onCandidateDetected` on the `MethodChannel`.
- [payment_notification_parser.dart](file:///p:/Project%2010_FlatMaates/lib/features/expense_detection/domain/payment_notification_parser.dart):
  - Local-only parser extracting integer-paise `amountPaise`, `PaymentDirection` (`outgoing`, `incoming`, `unknown`), `merchantOrPayee`, `sourceAppName`, `transactionRef`, and `confidence`.
- [detected_candidates_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/expense_detection/presentation/detected_candidates_screen.dart):
  - Added `WidgetsBindingObserver` resume refresh + `RefreshIndicator`.
  - Replaced static sample banner with live Android Notification Access status banner (`Enable Notification Access` when disabled).
  - Displays parsed amount, direction, source app, and transaction reference; prefills `CreateExpenseScreen` (`Shared`) and `CreatePersonalTransactionScreen` (`Personal`) without ever auto-creating ledger entries.

---

## Objective 2 — User Profile & Avatar Upload

### Database & Storage Migration
- [040_user_profile_and_avatar_storage.sql](file:///p:/Project%2010_FlatMaates/supabase/migrations/040_user_profile_and_avatar_storage.sql):
  - Applied to production Supabase (`qhffrpqgsjvvqjetfenc`) via `npx supabase db push --remote --yes`.
  - Created `avatars` storage bucket (`public = true`, `file_size_limit = 2097152`, MIME types `image/jpeg`, `image/png`, `image/webp`) with user-owned RLS policies (`(storage.foldername(name))[1] = auth.uid()::text`).

### Application Layer
- [user_profile.dart](file:///p:/Project%2010_FlatMaates/lib/features/profile/domain/user_profile.dart): `UserProfile` model and validation for full name, phone, UPI ID, and avatar MIME/2 MB limit.
- [user_profile_repository.dart](file:///p:/Project%2010_FlatMaates/lib/features/profile/data/user_profile_repository.dart): Reads/updates `public.users`, uploads/removes avatars in `avatars/<uid>/...`, and changes password via `supabase.auth.updateUser`.
- [profile_providers.dart](file:///p:/Project%2010_FlatMaates/lib/features/profile/presentation/profile_providers.dart), [profile_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/profile/presentation/profile_screen.dart), [edit_profile_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/profile/presentation/edit_profile_screen.dart):
  - Profile view with avatar (`Change photo` via Gallery/Camera/Remove), Full Name, Email, Phone, UPI ID, copyable User ID, Member Since, `[Edit Profile]`, `[Change Password]`, `[Security]`, `[Sign Out]`.
- [app_top_bar.dart](file:///p:/Project%2010_FlatMaates/lib/shared/widgets/app_top_bar.dart), [hub_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/hub/presentation/hub_screen.dart), [router.dart](file:///p:/Project%2010_FlatMaates/lib/app/router.dart):
  - Wired `/profile` and `/profile/edit`, TopBar avatar display & tap navigation, and Hub `Profile` tile.

---

## Objective 3 — Statement PDF Export & Email Delivery

- Verified [monthly_statement_detail_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/statements/presentation/monthly_statement_detail_screen.dart) (`Export PDF`, `Share PDF`, `Email Statement`) and [email_statement_dialog.dart](file:///p:/Project%2010_FlatMaates/lib/features/statements/presentation/email_statement_dialog.dart).
- Enhanced [email_settings_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/statements/presentation/email_settings_screen.dart) with verified email display, `Last Sent`, `Delivery Status`, and `Send Test Statement` trigger using `EmailStatementDialog`.

---

## Verification Results

- `flutter analyze --no-fatal-infos`: **0 errors** (command exited 0).
- `flutter test`: **161/161 tests passed** (154 existing + 4 tests in [payment_notification_parser_test.dart](file:///p:/Project%2010_FlatMaates/test/features/expense_detection/payment_notification_parser_test.dart) + 3 tests in [user_profile_test.dart](file:///p:/Project%2010_FlatMaates/test/features/profile/user_profile_test.dart)).
- Release APK build (`flutter build apk --release --dart-define=APP_ENV=production ...`): **PASS** (`build\app\outputs\flutter-apk\app-release.apk`, 69.0MB).
- Moto G85 5G (`ZA222M6CCT`, Android 16 / API 36):
  - APK installed and launched; Login screen verified on device.
  - `FlatMaatesNotificationListenerService` enabled and verified bound in `dumpsys notification` (`android.service.notification.INotificationListener$Stub$Proxy`).
  - Test payment notification (`Paid ₹450 to Swiggy via UPI Ref No 412345678901`) posted via `adb shell cmd notification post`.
  - Authenticated on-device UI walkthrough (Profile avatar upload, Expense Inbox review, and live Statement Email delivery) requires signing in with QA account credentials on the device.
