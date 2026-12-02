# FlatMaates — Private Testing Distribution Guide

> **Notice:** This document is for distributing the **private testing build** (`FlatMaates-testing.apk`) to friends and internal testers. It is **not** the Google Play Store release build.

---

## 1. Build Identity

| Property | Value |
| --- | --- |
| **Artifact** | `build/app/outputs/flutter-apk/FlatMaates-testing.apk` |
| **Version** | `1.0.0+2` |
| **Application ID** | `com.flatmaates.flatmaates.test` |
| **App Name** | `FlatMaates Test` |
| **Flavor / Variant** | `qa` / `testing` |
| **UI Indicator** | Clear `TEST BUILD` badge |
| **Notification Listener** | **Completely Disabled** (not declared in merged manifest) |
| **SHA-256** | `FA92CB37F4B7856BBF0ED4AE7C6CE54C4B08418724FE96613D2B127B6814F4BF` |

Because `com.flatmaates.flatmaates.test` uses a separate application ID, it can be installed alongside the production app (`com.flatmaates.flatmaates`) on the same Android device without overwriting data or causing package conflicts.

---

## 2. How Testers Install `FlatMaates-testing.apk`

1. Download `FlatMaates-testing.apk` (verify SHA-256 matches `FA92CB37F4B7856BBF0ED4AE7C6CE54C4B08418724FE96613D2B127B6814F4BF` if desired).
2. On the Android phone, open the downloaded APK file.
3. If prompted by Android (**Install unknown apps**), enable permission for the browser or file manager used to open the APK, then tap **Install**.
4. Open **FlatMaates Test** from the app drawer and confirm the `TEST BUILD` indicator is visible.

---

## 3. What Works in the Testing Build

- Email/password authentication (sign up, sign in, logout)
- Optional biometric app lock
- Creating a flat and joining an existing flat via invite code
- Shared expenses with equal splitting and shared ledger view
- Owner/admin controls (leave flat, remove member, cancel/void inappropriate transactions)
- Personal ledger, per-counterparty balances, and personal repayments
- Utility bills, reminders, and monthly utility generation
- Monthly statements: Shared PDF, Personal PDF, and Analytics PDF export/share
- Statement email delivery (via Resend `statements@heartlyf.in`)
- Realtime synchronization across flat members

---

## 4. What Is Intentionally Disabled in the Testing Build

- **Automatic UPI / Bank Notification Detection (`NotificationListenerService`):** Completely stripped from `com.flatmaates.flatmaates.test`. Testers do **not** grant Android Notification Access, and the Notification Detection settings screen shows that automatic detection is unavailable in the testing build.
- **Google Sign-In:** Currently deferred across all builds; use email and password authentication.

---

## 5. How Testers Report Bugs

When reporting an issue, please include:
1. Device model and Android version (e.g., Pixel 7 / Android 15)
2. App version (`1.0.0+2 — FlatMaates Test`)
3. Steps to reproduce the issue
4. Screenshot or screen recording (with sensitive personal details masked if needed)
5. Expected behavior vs. actual behavior
