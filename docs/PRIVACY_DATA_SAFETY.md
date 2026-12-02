# Privacy Policy, Terms of Service & Google Play Data Safety — FlatMaates

**Effective Date:** 2026-12-01  
**Application ID:** `com.flatmaates.flatmaates`  
**Support / Contact:** `support@flatmaates.app`

---

## 1. Google Play Data Safety Inventory

### A. Data Sent to Server (Supabase — Encrypted in Transit via HTTPS/TLS)
- **Account Information**: Email address, display name, Supabase Auth user ID (`auth.uid()`), optional profile avatar/UPI ID.
- **Flat & Membership Data**: Flat name, currency (`INR`), member roles (`OWNER` / `ADMIN` / `MEMBER`), membership status, presence status, and hashed invite codes (plaintext invite codes are never stored).
- **Shared Financial Data**: Shared expenses, integer-paise splits, immutable ledger entries, settlements, recurring utility bills, monthly closing/statement metadata, and audit logs.
- **Personal Financial Data**: Private personal transactions and personal repayments (isolated from shared flat balances).
- **In-App Notifications**: Notification items and user notification preferences.

### B. Device-Only Data (Never Uploaded to Server)
- **Raw Android Notification Content**: `FlatMaatesNotificationListenerService` reads selected device notification metadata/text **strictly on-device** to help identify possible shared expenses. Raw notification titles and text stay in local SQLite/Drift storage on the device and are **never** uploaded to Supabase, analytics, or remote logs.
- **Local Offline Cache**: User- and flat-scoped Drift SQLite cache (`allowBackup="false"` in `AndroidManifest.xml`), cleared on logout (`AppDatabase.clearUserCaches()`).
- **Biometric App Lock Preference**: Per-user boolean opt-in flag in `FlutterSecureStorage`. FlatMaates never accesses, reads, or stores raw fingerprint, face, or device PIN data; authentication is delegated to Android `BiometricPrompt` (`local_auth`).

### C. Permissions Audit
- `android.permission.INTERNET`: Required for HTTPS communication with Supabase.
- `android.permission.BIND_NOTIFICATION_LISTENER_SERVICE`: Optional user-granted service for local-only expense candidate detection.
- **SMS Permissions**: **NOT PRESENT** (`READ_SMS` and `RECEIVE_SMS` are not requested).
- **Dangerous Location / Contacts / Storage Permissions**: **NOT PRESENT**.

---

## 2. Privacy Policy (Production Summary)

1. **Authentication**: FlatMaates uses Supabase Authentication (email/password; Google OAuth when enabled) over HTTPS. Passwords are never stored locally by FlatMaates.
2. **Financial & Flat Data**: Shared flat expenses, utility bills, settlements, monthly statements, and personal ledger records are stored in Supabase PostgreSQL protected by Row-Level Security (`auth.uid()` and active flat membership).
3. **Notification Detection**: If you enable Notification Detection, FlatMaates processes selected device notifications locally on your device to suggest candidate expenses for your review. Raw notification content is never uploaded to the server, and detection never creates expenses automatically. You can disable it anytime in Settings or Android System Settings.
4. **Biometric App Lock**: Optional biometric/device-PIN lock uses Android's system `BiometricPrompt`. No biometric data leaves your device.
5. **Infrastructure & Email**: Backend services run on Supabase PostgreSQL/Auth. Monthly statement email delivery (when configured) transmits statement summaries only to the requesting authenticated flat member.
6. **Data Retention & Account Deletion**: Financial ledger entries are immutable for accounting integrity. Users may leave flats, clear local caches by signing out, or request account deletion via `support@flatmaates.app`.
7. **Security Practices**: HTTPS-only (`usesCleartextTraffic="false"`), Android Auto Backup disabled (`allowBackup="false"`), server-authoritative RPCs, and append-only audit logs.

---

## 3. Terms of Service (Summary)
- FlatMaates is a shared-living expense, utility, and personal ledger tracker. FlatMaates does not execute UPI/bank money transfers; users record and settle balances outside the app and confirm settlements inside the app.
- Users are responsible for verifying detected or manually entered amounts before approving shared expenses.
- Abuse, unauthorized access attempts, or tampering with shared flat records is prohibited.
