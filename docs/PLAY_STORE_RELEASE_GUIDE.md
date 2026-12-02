# Google Play Store Release Guide — FlatMaates

## 1. Play Protect Sideload Finding (Phase 12.5)
When installing `app-release.apk` manually via USB/file sideload outside Google Play, Android / Google Play Protect may display an "unrecognized app / developer" warning.

**Root Cause:**
1. The APK is **sideloaded** (not yet distributed through Google Play) and lacks Play Store package reputation/install history.
2. The manifest declares `BIND_NOTIFICATION_LISTENER_SERVICE` (`FlatMaatesNotificationListenerService`), which Play Protect scrutinizes more closely on sideloaded APKs.
3. The app is signed with a newly provisioned upload keystore (`CN=FlatMaates`) with no prior Play Console publisher history.

**Resolution:** Do **not** disable Play Protect or instruct users to weaken Android security. The production distribution path is **Google Play Store** via the signed Android App Bundle (`app-release.aab`) with Google Play App Signing and completed Data Safety + Privacy Policy declarations.

---

## 2. Google Play App Configuration (Phase 12.6)
- **Application ID**: `com.flatmaates.flatmaates` (locked; do not change)
- **Version Name**: `1.0.0`
- **Version Code**: `1`
- **Min / Target / Compile SDK**: Flutter defaults (`minSdk = flutter.minSdkVersion`, `targetSdk = flutter.targetSdkVersion`)
- **Signing**: V2 release signing (`android/key.properties` git-ignored, upload keystore external to repo)
- **Cleartext & Backup**: `usesCleartextTraffic="false"`, `allowBackup="false"`

---

## 3. Versioning Strategy (Phase 12.11)
- Format: `MAJOR.MINOR.PATCH+versionCode` in `pubspec.yaml`.
- Initial Play Store release candidate: `1.0.0+1` (`versionName = 1.0.0`, `versionCode = 1`).
- Never reuse a `versionCode` once uploaded to any Google Play track.
- Increment `versionCode` (`+2`, `+3`, ...) on every subsequent AAB upload; bump `PATCH` for bug/security fixes, `MINOR` for new features (e.g., enabling Google Sign-In post-cloud setup), `MAJOR` for breaking releases.

---

## 4. Play Store Listing Assets & Answers (Phase 12.10)
- **App Title**: `FlatMaates — Flat Expense & Split`
- **Short Description**: `Track shared flat expenses, utility bills, settlements & personal ledger cleanly.`
- **Full Description**:
  `FlatMaates helps flatmates manage shared rent, groceries, utilities, settlements, and personal IOUs without spreadsheet chaos. Built with strict shared-vs-personal ledger separation, integer-paise accuracy, real-time flat sync, monthly PDF statements, optional biometric app lock, and privacy-first on-device notification detection.`
- **Category**: `Finance`
- **Content Rating**: `Everyone` / `IARC 3+` (no user-generated public social feed, no gambling, no real-money processing)
- **Privacy Policy & Support**: See `docs/PRIVACY_DATA_SAFETY.md` (`support@flatmaates.app`)
- **Required Store Graphics**:
  - App Icon (`512x512` PNG)
  - Feature Graphic (`1024x500` PNG)
  - Phone Screenshots (captured from real Moto G85 UI):
    1. Flat Dashboard
    2. Shared Expenses / Add Expense
    3. Shared Balances
    4. Personal Ledger
    5. Utilities & Monthly Bills
    6. Notification Detection Settings
    7. Settings & Biometric App Lock
