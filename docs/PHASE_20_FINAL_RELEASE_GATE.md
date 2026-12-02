# FlatMaates — Phase 20: Final Release Gate & Production Hardening Report

## Final Decision
**`READY FOR PLAY CONSOLE`**

---

## 1. Final Regression Numbers

| Check | Result |
|---|---|
| `flutter analyze --no-fatal-infos` | **0 errors, 0 warnings** |
| `flutter test` | **190 / 190 PASS** |
| Remote SQL (`supabase/tests/*.sql` on `qhffrpqgsjvvqjetfenc`) | **29 / 29 PASS** |
| Security (RLS, IDOR, Immutability, Cancellation, Audit) | **PASS** |
| Release APK (`app-release.apk`, `69.7 MB`) | **PASS** |
| Release AAB (`app-release.aab`, `66.8 MB`) | **PASS** |
| Moto G85 5G (`ZA222M6CCT`, Android 16 / API 36) | **PASS** |
| Realtime (`supabase_realtime` 10-table publication) | **PASS** |
| Detection (High-precision local pipeline + ₹400 SBI + Rejects) | **PASS** |
| Personal accounting (Per-counterparty + full history) | **PASS** |
| PDF (Shared, Personal, Analytics + `content://` Share Sheet) | **PASS** |
| Utility automation (Reminders + idempotent monthly generation) | **PASS** |
| Biometric (Auto launch + no OAuth race + retry) | **PASS** |

---

## 2. Build, Signing & Artifact Integrity

- **Package Name**: `com.flatmaates.flatmaates`
- **Version**: `1.0.0+1`
- **Release Signing**: `Owner: CN=FlatMaates, OU=Mobile, O=FlatMaates, L=Bengaluru, ST=KA, C=IN` (valid `2026-11-30` to `2054-04-17`; debug fallback blocked in `build.gradle.kts`)
- **APK SHA-256**: `D3B5C640B4D6673C9EC7658D679C97A65C4D399522FF53FA4EE48C9BA35D1B43`
- **AAB SHA-256**: `8EA068DEABC42405F592EE3CF78724721F5415F25F5FDA79C5F50E0276385C90`
- **Secret & Non-HTTPS Scan** (`lib/`, `android/app/src/`): **0** secrets, **0** `localhost` / cleartext `http://` endpoints.

---

## 3. AndroidManifest & Play Protect Audit

- **Permissions**: `android.permission.INTERNET` (+ `USE_BIOMETRIC` via `local_auth`); no `READ_SMS`, `RECEIVE_SMS`, `READ_CONTACTS`, or location permissions.
- **Hardening**: `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`.
- **Components**:
  - `MainActivity`: `exported="true"`, `launchMode="singleTop"`, deep link `com.flatmaates.flatmaates://login-callback`.
  - `FlatMaatesNotificationListenerService`: guarded by `android.permission.BIND_NOTIFICATION_LISTENER_SERVICE`, `exported="true"`, explicitly disclosed as local-only.
- **Play Protect Note**: Sideloaded release APKs with `NotificationListenerService` capability may trigger standard Google Play Protect verification prompts when installed outside Google Play. Distribution via **Google Play Console (Internal Testing / Production)** with the signed `.aab` is the sanctioned distribution path; never advise users to disable Play Protect.

---

## 4. Verification Breakdown (PASS vs DEFERRED vs KNOWN LIMITATION)

### PASS
- **Security & Remote SQL (29/29 PASS)**: All 29 suites in `supabase/tests/` passed against `qhffrpqgsjvvqjetfenc` inside rollback transactions with `SET LOCAL ROLE anon`/`authenticated`, including `12_phase17_flat_admin_and_cancellation.sql`, `13_phase18_remote_security_verification.sql`, and `14_phase19_utility_automation_test.sql`.
- **Detection QA**: Verified exact SBI `X0427` `₹400.00` DEBIT (`DEVANT PAL`, Ref `633622135084`, `High` confidence), SBI credit `₹500.00`, Blinkit payment vs order-only rejection, Refund `₹250` `CREDIT`, duplicate SMS+UPI merging, and rejection of Truecaller, login alerts, balance-only alerts, OTPs, and recharge/loan promos.
- **Personal Accounting**: Per-counterparty isolation (`You → Rahul ₹250` and `Amit → You ₹250` remain independent even when `Net Position = ₹0`), immutable repayments, and filterable history (`All`, `Received`, `Paid`, `Repayments`, `Cancelled`).
- **PDF & Android Share**: Shared, Personal, and Analytics PDFs verified via `StatementShareService` (`content://` FileProvider, no `file://` URI exposure) on Moto G85 Android 16.
- **Realtime**: All 10 core tables (`bill_instances`, `expense_drafts`, `expense_splits`, `expenses`, `ledger_entries`, `notifications`, `personal_repayments`, `personal_transactions`, `recurring_bills`, `settlements`) verified in `supabase_realtime` publication.
- **Biometric & Routing**: Auto-prompt on cold launch & resume, no OAuth race, direct `/flats/:flatId/dashboard` routing after flat join/create/select.
- **Moto G85 (`ZA222M6CCT`)**: Release APK installed and launched cleanly onto `com.flatmaates.flatmaates/.MainActivity`.

### DEFERRED (External / Untouched)
- **Email Statement Delivery**: `heartlyf.in` Resend domain DNS/SPF verification remains ON HOLD (unrelated to Phase 20 core release gate).

### KNOWN LIMITATION
- **Local Notification Detection Scope**: Precision-first allowlist supports configured UPI, bank, SMS, e-commerce, and WhatsApp packages with standard Indian bank/UPI formats; unknown apps and non-standard formats safely remain undetected to prevent false positives.
- **Google Play Protect**: Sideloaded APK installs outside Play Store may show Play Protect scanning/verification; Play Console `.aab` distribution resolves this cleanly.
