# FlatMaates — Privacy Policy

**Effective Date:** December 2, 2026  
**Application:** FlatMaates (`com.flatmaates.flatmaates`)  
**Target Public URL (Pending Deployment):** `https://devantpal.in/flatmaates/privacy-policy`  
**Contact Email:** `support@flatmaates.app`

---

## 1. Overview

FlatMaates is a shared household expense, personal ledger, utility tracking, and monthly statement application for flatmates. This Privacy Policy explains what information FlatMaates collects, how it is processed and stored, how optional on-device features work, and what rights you have over your data.

---

## 2. Information We Collect and Process

### 2.1 Account and Authentication Data
- **Email address and account credentials:** Used to register, sign in, and authenticate your FlatMaates session via **Supabase Auth** (email/password authentication).
- **Display name / profile metadata:** Used to identify you to members of the flats you create or join.
- *Note on Google Sign-In:* Google OAuth sign-in is not enabled in the current release (`1.0.0+2`).

### 2.2 Flat, Membership, and Household Financial Data
When you create or join a flat and use FlatMaates, the following data is stored in our **Supabase** backend (**PostgreSQL** with Row-Level Security):
- **Flat & member information:** Flat name, invite code, membership status, and member roles (e.g., owner/admin/member).
- **Shared expenses & splits:** Expense title, amount, currency, payer, split breakdown, category, timestamps, and cancellation/void audit status.
- **Personal transactions & repayments:** 1-on-1 personal ledger entries, counterparty references, repayment records, and derived balances.
- **Settlements:** Flatmate settlement records and reconciliation history.
- **Utility bills:** Recurring utility schedules, bill instances, due dates, and reminders.
- **Monthly statements:** Generated monthly statement summaries for shared and personal activity.

### 2.3 PDF Generation and Email Statement Delivery
- **PDF generation:** Shared, Personal, and Analytics PDF statements are generated on-demand from your authorized flat and personal ledger data so you can view, export, or share them using your device's share sheet.
- **Email statement delivery:** When you explicitly choose to email a monthly statement, a **Supabase Edge Function** sends the statement email through **Resend** (using the verified sender domain `heartlyf.in`, `FlatMaates <statements@heartlyf.in>`) to the authorized recipient email address and logs delivery metadata (`statement_deliveries`) for auditability.

### 2.4 Optional Notification-Based Payment Detection (Android Only)
FlatMaates offers an **optional** Android Notification Listener feature (`FlatMaatesNotificationListenerService`) to help detect payment notifications from **configured supported apps and notification formats** (such as selected UPI, bank, SMS messaging, e-commerce, and messaging apps).
- **Android Notification Listener permission:** Disabled by default. You must explicitly grant Android Notification Access in system settings, and you can revoke it at any time in FlatMaates Settings or Android System Settings.
- **Local-only raw notification processing:** Notification content is filtered and parsed **locally on your device**. Raw notification payloads are stored only in an on-device SQLite store (`NotificationCandidateStore`) and are **not** uploaded to FlatMaates servers.
- **User-approved conversion:** Notification detection never creates expenses or ledger entries automatically. Only after you manually review and approve/convert a detected payment candidate is a financial record (shared expense or personal transaction) created and synchronized to Supabase.
- **Blocked sources:** Social, dialer, email, and caller-ID apps (such as Truecaller, Gmail, Instagram, Facebook, Dialer) are explicitly excluded.

### 2.5 Biometric / Device Credential App Lock
FlatMaates supports optional biometric or device-credential app lock using Android's system biometric prompt. Authentication is performed **entirely by the Android operating system on your device**. FlatMaates **never accesses, receives, or stores** your fingerprint, face data, or device PIN.

---

## 3. How We Use Information

We process your data strictly to:
- Authenticate your account and enforce flat membership access controls.
- Calculate shared balances, personal counterparty balances, settlements, and utility schedules.
- Generate monthly PDF statements and deliver statement emails when requested by you.
- Provide optional, local-only payment candidate detection on your device.
- Maintain financial audit trails (for example, voiding/cancelling expenses rather than silently deleting financial history).

FlatMaates does **not** sell your personal data, does **not** show third-party advertising, and does **not** use advertising SDKs.

---

## 4. Third-Party Services

FlatMaates relies on the following infrastructure providers solely to operate the service:
- **Supabase** (Authentication, PostgreSQL database, Realtime sync, and Edge Functions) — stores account, flat, and financial records protected by Row-Level Security (RLS).
- **Resend** (Transactional Email API) — processes statement email delivery when you trigger an email statement export.

---

## 5. Security Practices

- **Transport security:** All network communication between the FlatMaates app and Supabase uses encrypted **HTTPS/TLS**. Cleartext HTTP traffic is disabled (`android:usesCleartextTraffic="false"`).
- **Database security:** PostgreSQL Row-Level Security (RLS) policies restrict data access so users can only access flats, expenses, personal ledgers, and statements they are authorized to view or modify.
- **Backup restriction:** Android automatic cloud backup of app-private storage is disabled (`android:allowBackup="false"`).
- **Financial immutability & auditability:** Financial records are audited rather than silently deleted, with server-authoritative balance calculations.

---

## 6. Data Retention and Deletion

- **Account & flat data:** Retained while your account and flat memberships remain active so flatmates retain accurate shared financial history and audit trails.
- **On-device notification candidates:** Stored locally on your device and can be ignored, cleared, or removed by uninstalling the app or clearing app data.
- **Deletion requests:** You may request account or personal data deletion by contacting `support@flatmaates.app`. Where shared flat accounting requires preserving multi-party financial integrity, personal identifiers are removed or anonymized in accordance with applicable law while preserving non-repudiation of settled shared ledgers where necessary.

---

## 7. Your Rights

Depending on your jurisdiction, you have the right to:
- Access and export your shared and personal financial statements (via PDF export).
- Correct or void inaccurate entries through authorized flat/personal workflows.
- Disable optional Notification Access or biometric lock at any time.
- Request deletion of your account by contacting `support@flatmaates.app`.

---

## 8. Children's Privacy

FlatMaates is intended for adults managing shared household finances and is not directed to children under 13 (or the applicable age of digital consent in your jurisdiction).

---

## 9. Changes to This Policy

We may update this Privacy Policy to reflect improvements or legal requirements. The updated effective date will be posted at the top of this page.

---

## 10. Contact Us

If you have questions about this Privacy Policy or wish to exercise your data rights, contact:  
**Email:** `support@flatmaates.app`
