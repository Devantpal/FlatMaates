# Phase 25 — Play Store Launch Preparation + Private Testing Distribution

**Project:** `FlatMaates` (`P:\Project 10_FlatMaates`)  
**Version:** `1.0.0+2`  
**Supabase Remote:** `qhffrpqgsjvvqjetfenc`  
**Device Verified:** Moto G85 5G (`ZA222M6CCT`, Android 16 / API 36)

---

## 1. Repository Safety Audit

- **Branch:** `main`
- **Remote:** `origin https://github.com/Devantpal/FlatMaates.git`
- **Latest Commit / Tag:** `cfdaa45 release: prepare FlatMaates v1.0.0` (tag `v1.0.0`)
- **Working Tree:** Contains uncommitted changes from Phase 11–25 work plus untracked `flatmates.zip` (recommended to commit/clean before tagging a final Play Store release commit).
- **Secrets & Localhost Scan:** `0` matches across `lib/**/*.dart`, `android/app/src/**/*.*`, and `supabase/functions/**/*.ts` for `GOCSPX-`, `service_role`, hardcoded `RESEND_API_KEY` / `re_...`, `sbp_`, `http://localhost`, or `http://127.0.0.1`.

---

## 2. Build Variants & Artifact Hashes

| Artifact | Flavor | Package ID | App Name | Listener | Size | SHA-256 |
| --- | --- | --- | --- | --- | --- | --- |
| `build/app/outputs/bundle/productionRelease/FlatMaates-production.aab` | `production` | `com.flatmaates.flatmaates` | `FlatMaates` | Enabled | 66.8 MB | `F2F11B9DA4E964CC91A0408A11480037972650BE6888BC81C8CB9A78396F74C3` |
| `build/app/outputs/flutter-apk/FlatMaates-production.apk` | `production` | `com.flatmaates.flatmaates` | `FlatMaates` | Enabled | 69.7 MB | `BC21366308257C32975AA862A53DAB7EC4E466710007C84E355B170ED938AF49` |
| `build/app/outputs/flutter-apk/FlatMaates-testing.apk` | `qa` (`testing`) | `com.flatmaates.flatmaates.test` | `FlatMaates Test` | **Disabled** | 69.7 MB | `FA92CB37F4B7856BBF0ED4AE7C6CE54C4B08418724FE96613D2B127B6814F4BF` |

All three artifacts are signed with the release/upload certificate (`CN=FlatMaates, OU=Mobile, O=FlatMaates, L=Bengaluru, ST=KA, C=IN`, valid `2026-11-30` to `2054-04-17`).

---

## 3. Dual-Variant Verification on Moto G85 5G (`ZA222M6CCT`)

- Both `com.flatmaates.flatmaates` and `com.flatmaates.flatmaates.test` are installed side-by-side (`pm list packages | grep flatmaates`).
- `dumpsys notification` confirms:
  - `com.flatmaates.flatmaates/com.flatmaates.flatmaates.FlatMaatesNotificationListenerService` is bound and active (`INotificationListener$Stub$Proxy`).
  - `com.flatmaates.flatmaates.test` has **zero** notification listener registrations.
- Merged manifest checks confirm `PROD_HAS_LISTENER=True`, `QA_HAS_LISTENER=False`, and `QA_HAS_SERVICE=False`.
- Prominent in-app disclosure verified in `lib/features/expense_detection/presentation/notification_detection_settings_screen.dart` (local-only processing, revocable anytime, never creates expenses automatically).

---

## 4. Privacy, Email Delivery & OAuth Status

- **Privacy & Data Safety:** Documented in `docs/PRIVACY_DATA_SAFETY.md` (`allowBackup="false"`, `usesCleartextTraffic="false"`, `INTERNET` + optional `BIND_NOTIFICATION_LISTENER_SERVICE`, no `READ_SMS`/`RECEIVE_SMS`/contacts/location).
- **Privacy Policy Public HTTPS URL:** **ACTION REQUIRED** — `docs/PRIVACY_DATA_SAFETY.md` exists locally, but no public HTTPS Privacy Policy URL is hosted yet.
- **Email Delivery:** `READY` — Supabase Edge Function secrets `RESEND_API_KEY` and `RESEND_FROM_EMAIL` (`FlatMaates <statements@heartlyf.in>`) are configured on `qhffrpqgsjvvqjetfenc` with verified domain `heartlyf.in`.
- **Google OAuth:** `DEFERRED` — intentionally not enabled for v1.0.0 and not claimed in store listing.

---

## 5. Final Verification Results

- `flutter analyze --no-fatal-infos`: **PASS** (`0` errors)
- `flutter test`: **PASS** (`196/196` tests passing)
- Remote Supabase SQL test suites (`supabase/tests/*.sql` on `qhffrpqgsjvvqjetfenc`): **PASS** (`29/29` suites passing, `0` failures)

---

## 6. Deliverables Created in Phase 25

- `docs/PRIVATE_TESTING_DISTRIBUTION.md`
- `docs/PLAY_STORE_LISTING.md`
- `docs/PLAY_STORE_SCREENSHOTS.md`
- `docs/PLAY_CONSOLE_SUBMISSION_CHECKLIST.md`
- `docs/PHASE_25_PLAY_STORE_PREPARATION.md`

---

## PHASE 25 STATUS

```text
PHASE 25 STATUS
- Repo & Secret Audit: PASS
- Production AAB (1.0.0+2): PASS
- Production APK (1.0.0+2): PASS
- Testing APK (1.0.0+2): PASS
- Testing Notification Listener Disabled: PASS
- Moto G85 Dual QA: PASS
- Email Delivery (heartlyf.in): READY
- Google OAuth: DEFERRED
- Flutter Analyze & Tests: PASS (196/196)
- Remote SQL Tests: PASS (29/29)
- Play Console Checklist: ACTION REQUIRED
- FINAL STATUS: BLOCKED (Pending public HTTPS Privacy Policy URL & external Play Console submission assets/setup)
```
