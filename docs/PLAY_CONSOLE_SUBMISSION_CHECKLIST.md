# FlatMaates — Google Play Console Submission Checklist

**Target Release:** `1.0.0+2` (`com.flatmaates.flatmaates`)  
**Release Artifact:** `build/app/outputs/bundle/productionRelease/FlatMaates-production.aab`

| # | Submission Item | Status | Notes |
| --- | --- | --- | --- |
| 1 | Production package name (`com.flatmaates.flatmaates`) | **READY** | Verified in `build.gradle.kts` and production merged manifest |
| 2 | Version code & version name (`1.0.0+2`) | **READY** | Verified in `pubspec.yaml` and release build artifacts |
| 3 | Signed production AAB (`FlatMaates-production.aab`) | **READY** | Signed with upload/release keystore (`CN=FlatMaates`), SHA-256 verified |
| 4 | Production APK (`FlatMaates-production.apk`) | **READY** | Built & verified for manual/emergency installation |
| 5 | Testing APK (`FlatMaates-testing.apk`, `.test`) | **READY** | Built, side-by-side verified, `NotificationListenerService` disabled |
| 6 | ProGuard / R8 & shrinkResources | **READY** | Release build succeeded and smoke-tested on Moto G85 (Android 16) |
| 7 | `allowBackup="false"` & `usesCleartextTraffic="false"` | **READY** | Verified in merged manifest & `docs/PRIVACY_DATA_SAFETY.md` |
| 8 | No hardcoded secrets or localhost URLs in source | **READY** | Repo scan returned 0 secret/localhost matches |
| 9 | Prominent Notification Listener disclosure in-app | **READY** | Verified in `notification_detection_settings_screen.dart` |
| 10 | Data Safety inventory prepared | **READY** | Documented in `docs/PRIVACY_DATA_SAFETY.md` |
| 11 | **Public HTTPS Privacy Policy URL** | **ACTION REQUIRED** | `docs/PRIVACY_DATA_SAFETY.md` exists locally; must be hosted on a public HTTPS URL before Play submission |
| 12 | Google Play Developer account & app creation | **ACTION REQUIRED** | External Play Console step |
| 13 | Play App Signing enrollment | **ACTION REQUIRED** | External Play Console step when uploading first AAB |
| 14 | App icon (512×512 PNG) | **ACTION REQUIRED** | Export/upload high-res store icon asset in Play Console |
| 15 | Feature graphic (1024×500 PNG) | **ACTION REQUIRED** | Design and upload in Play Console |
| 16 | Store screenshots (2–8 phone screenshots) | **ACTION REQUIRED** | Capture clean screenshots per `docs/PLAY_STORE_SCREENSHOTS.md` |
| 17 | Store listing text (Title, Short & Full Description) | **READY** | Drafted and verified accurate in `docs/PLAY_STORE_LISTING.md` |
| 18 | Content rating questionnaire (IARC) | **ACTION REQUIRED** | Complete in Play Console |
| 19 | Target audience & age group declaration | **ACTION REQUIRED** | Complete in Play Console |
| 20 | Data Safety form completion in Play Console | **ACTION REQUIRED** | Fill using `docs/PRIVACY_DATA_SAFETY.md` |
| 21 | App access instructions for Play reviewers | **ACTION REQUIRED** | Provide a dedicated non-production/reviewer test email+password in Play Console |
| 22 | Notification Listener policy justification (if requested) | **READY** | Local-only, opt-in, manual-review expense draft detection documented |
| 23 | Advertising ID declaration | **NOT APPLICABLE** | App contains no ads or ad SDKs (confirm "No" in Play Console) |
| 24 | Google Sign-In OAuth production config | **NOT APPLICABLE** | Intentionally deferred for v1.0.0; not claimed in store listing |
