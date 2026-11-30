# FlatMaates — Security Release Checklist

- [x] **No hardcoded secrets**: Verified across `lib/`, `android/app/src/`, `test/`, and `docs/`.
- [x] **No `service_role` in client**: Only `SUPABASE_ANON_KEY` (publishable/anon key) passed via `--dart-define`.
- [x] **Production URL validation**: `EnvConfig` rejects `http://`, `localhost`, `127.0.0.1`, `10.0.2.2`, and `0.0.0.0` when `APP_ENV=production`.
- [x] **Android manifest hardening**: `INTERNET` declared, `android:allowBackup="false"`, `android:usesCleartextTraffic="false"`.
- [x] **Release signing**: `android/key.properties` git-ignored; `build.gradle.kts` fails closed if missing on release tasks.
- [x] **RLS & RPC security**: 25 `public` tables have RLS enabled; 0 `SECURITY DEFINER` functions missing `search_path`; `24/24` SQL security/E2E suites pass.
- [x] **Account & flat isolation**: `AppDatabase.clearUserCaches()` clears cached Drift tables and `SyncOutbox` on logout; `LastSelectedFlatStore` and dashboard cache keys scoped by `userId` + `flatId`.
- [x] **Notification privacy**: `FlatMaatesNotificationListenerService` and `NotificationCandidateStore` store raw notification content strictly on-device; never uploaded to Supabase.
- [x] **Google Sign-In**: Explicitly `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`.
