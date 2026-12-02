# Final Play Store Release Checklist — FlatMaates v1.0.0 (Build 1)

- [x] `applicationId` locked to `com.flatmaates.flatmaates`
- [x] `versionName = 1.0.0`, `versionCode = 1` (`pubspec.yaml`)
- [x] `dart analyze` = `0 issues`
- [x] `flutter test --no-pub` = `149/149` PASS
- [x] Remote PostgreSQL SQL security & E2E suites = `26/26` PASS (`001–039` migrations applied)
- [x] Security & privacy scan clean across `lib/`, `android/app/src/`, `supabase/` (no `service_role`, no JWTs, no `READ_SMS`/`RECEIVE_SMS`, no cleartext APIs)
- [x] `android/key.properties` & upload keystore kept outside Git
- [x] Signed release APK (`68.2MB`) & AAB (`65.5MB`) built with `APP_ENV=production` and verified (`CN=FlatMaates`)
- [x] SHA-256 recorded for `app-release.apk` (`D43D3B115BE2779FEF46C4A39F12C218D4FC5B8B4120E6612189420A29ECF870`) and `app-release.aab` (`9CE0FB9F67A6D38A57EEE0C1FE4F530AB706A3B7C1D5388A992A2020E7FBECBE`)
- [x] Moto G85 (Android 16 / API 36) release install & live QA passed (`0` crashes / `0` ANRs)
- [x] `docs/PRIVACY_DATA_SAFETY.md` and `docs/PLAY_STORE_RELEASE_GUIDE.md` prepared
- [ ] External Google Cloud OAuth Client + Supabase Google Provider (`DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`, see `docs/GOOGLE_AUTH_SETUP.md`)
- [ ] Upload `app-release.aab` + store graphics/screenshots + Data Safety form to Google Play Console
