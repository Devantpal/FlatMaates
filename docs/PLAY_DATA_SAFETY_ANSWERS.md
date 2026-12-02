# FlatMaates — Google Play Data Safety Form Answers

**Package:** `com.flatmaates.flatmaates` (`1.0.0+2`)  
**Privacy Policy URL (Live HTTPS):** `https://devantpal.in/flatmaates/privacy-policy`  
**Source of Truth:** Actual FlatMaates Flutter + Android + Supabase implementation (`docs/PRIVACY_DATA_SAFETY.md`, `FlatMaatesNotificationListenerService.kt`, `supabase/functions/send-statement-email/index.ts`).

---

## 1. High-Level Data Safety Declarations

| Question | Answer | Notes |
| --- | --- | --- |
| Does your app collect or share any of the required user data types? | **Yes** | Account info & user-entered financial/household records stored in Supabase |
| Is all of the user data collected by your app encrypted in transit? | **Yes** | HTTPS/TLS enforced (`usesCleartextTraffic="false"`) |
| Do you provide a way for users to request that their data is deleted? | **Yes** | Users can request deletion via `support@flatmaates.app` |
| Does your app use Advertising ID? | **No** | No ads or ad SDKs |

---

## 2. Category-by-Category Data Safety Answers

### A. Personal Info — Email Address & Name / User ID
- **Collected:** Yes
- **Shared with third parties:** No (used internally with Supabase infrastructure processor for auth/flat membership; email statements are sent via Resend only when explicitly triggered by the user)
- **Purpose:** Account management, App functionality
- **Required or Optional:** Required (email/password authentication is required to use the app)
- **Retention / Deletion:** Retained while account is active; deletion available via `support@flatmaates.app`

### B. Financial Info — User-Entered Household & Personal Ledger Records
*(Shared expenses, expense splits, personal transactions, personal repayments, settlements, utility bills, and monthly statements)*
- **Collected:** Yes (stored in Supabase PostgreSQL with Row-Level Security)
- **Shared with third parties:** No (visible only to authorized members of the same flat or counterparty, enforced by RLS; not sold or shared with advertisers/brokers)
- **Purpose:** App functionality (shared flat accounting, personal ledger, utilities, monthly statements, PDF/email export)
- **Required or Optional:** Optional per feature (user-initiated entries)
- **Retention / Deletion:** Retained for financial auditability while flat/account is active; inappropriate entries are voided/cancelled with audit trail rather than silently deleted; account deletion requests handled via `support@flatmaates.app`

### C. Messages / Notification Content (Android Notification Listener)
- **Collected (uploaded to server):** **No** — raw notification content is **never** uploaded to FlatMaates servers.
- **How it works (important distinction):**
  1. **Android Notification Listener permission (`BIND_NOTIFICATION_LISTENER_SERVICE`):** Disabled by default; optional; requires explicit user grant in Android System Settings.
  2. **Local processing only:** `FlatMaatesNotificationListenerService` filters notifications from configured supported packages and extracts normalized candidate fields **locally on the device** into SQLite (`NotificationCandidateStore`).
  3. **Normalized payment candidate data:** Remains on-device until the user ignores it or manually approves/converts it.
  4. **Server synchronization:** Only **after** the user explicitly approves/converts a candidate into a shared expense or personal transaction is the resulting financial record synced to Supabase.

### D. Email Statement Delivery (Resend)
- **Collected / Processed:** Authorized recipient email address and statement payload when the user triggers "Email Statement".
- **Processor:** Sent via Supabase Edge Function (`send-statement-email`) through **Resend** (`FlatMaates <statements@heartlyf.in>`), with delivery metadata logged in `statement_deliveries`.
- **Purpose:** App functionality (user-requested statement delivery).

### E. Biometric / Device Credential Authentication
- **Collected:** **No**
- **Shared:** **No**
- **Explanation:** Biometric/device-credential lock uses Android's local system biometric prompt (`AppLockGate`). FlatMaates never accesses, receives, or stores fingerprint, face, or PIN data.

### F. App Activity / Diagnostics / Location / Contacts / SMS
- **Location:** Not collected.
- **Contacts:** Not collected.
- **SMS Permission (`READ_SMS` / `RECEIVE_SMS`):** Not requested and not collected.
- **Ads / Analytics SDKs:** None.
