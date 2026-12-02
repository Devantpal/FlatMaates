# FlatMaates — Notification Listener Google Play Review Declaration

**Target Package:** `com.flatmaates.flatmaates` (`1.0.0+2`)  
**Privacy Policy URL (Live HTTPS):** `https://devantpal.in/flatmaates/privacy-policy`  
**Service Component:** `com.flatmaates.flatmaates/.FlatMaatesNotificationListenerService` (`android.permission.BIND_NOTIFICATION_LISTENER_SERVICE`)

---

## 1. Build Variant Separation (Verified)

| Variant | Package ID | `NotificationListenerService` | Purpose |
| --- | --- | --- | --- |
| **Production** (`production`) | `com.flatmaates.flatmaates` | **Present & Enabled** (opt-in by user) | Google Play production release |
| **Testing** (`qa`) | `com.flatmaates.flatmaates.test` | **Completely Absent** (stripped from merged manifest) | Private/direct device testing |

---

## 2. Why the Permission Is Required

FlatMaates helps flatmates track shared household expenses and personal transactions without forgetting everyday UPI, bank, utility, or food/grocery payments. Requesting optional Android Notification Access allows FlatMaates to detect payment notifications from **configured supported apps and notification formats** and present them as reviewable expense drafts inside the app.

FlatMaates intentionally avoids invasive `READ_SMS` / `RECEIVE_SMS` permissions and instead relies strictly on optional, revocable Notification Access.

---

## 3. What Notification Information Is Processed

`FlatMaatesNotificationListenerService` inspects notifications **only** when:
- The user has enabled detection in FlatMaates (`NotificationCandidateStore.isDetectionEnabled`), and
- The notification is not ongoing (`!sbn.isOngoing`) and not a group summary (`!FLAG_GROUP_SUMMARY`), and
- The source package is not in `BLOCKED_PACKAGES` (e.g., Truecaller, Dialer, Gmail, Instagram, Facebook, Snapchat, Twitter, SystemUI), and
- The source package and content match configured supported financial/SMS/e-commerce/messaging packages and semantic payment validation rules (`shouldCapture`).

Extracted candidate fields (package name, normalized title/body snippet, extracted amount/direction/merchant where applicable, timestamp) are stored **only** in the local on-device SQLite database (`NotificationCandidateStore`).

---

## 4. Where Processing Occurs

**100% locally on the user's Android device.**
- Raw notification content is **never** uploaded to Supabase or any external server.
- No background synchronization of raw notifications exists.

---

## 5. How Users Control the Feature

- **Prominent In-App Disclosure:** `NotificationDetectionSettingsScreen` clearly explains before enabling that:
  - Processing is **local-only** and raw notification content is not uploaded to the server.
  - Access is **revocable anytime** in FlatMaates Settings or Android System Settings.
  - Detection **never creates expenses or ledger entries automatically**.
- **Opt-In & Revocable:** Users must manually tap *Open Android Notification Access* and grant permission in Android System Settings, and can disable or revoke it at any time.

---

## 6. How Detected Payments Become Financial Records

1. A matching payment notification is saved locally as a pending candidate.
2. The user opens **Detected Candidates** (`DetectedCandidatesScreen`) in FlatMaates.
3. The user chooses to **Ignore**, **Mark Reviewed**, or manually **Approve / Convert** the candidate into a Shared Expense or Personal Transaction.
4. Only upon explicit user approval/submission is the resulting financial record sent to Supabase over HTTPS/TLS.
