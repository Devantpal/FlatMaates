# FlatMaates — Production Runbook

## 1. Build & Signing Procedure
1. Ensure `android/key.properties` is present locally (never commit) pointing to the production upload `.jks` keystore.
2. Build release artifacts using PowerShell (never hardcode keys in source):
   ```powershell
   flutter build apk --release --no-pub `
     --dart-define=APP_ENV=production `
     --dart-define=SUPABASE_URL="https://qhffrpqgsjvvqjetfenc.supabase.co" `
     --dart-define=SUPABASE_ANON_KEY="<PUBLISHABLE_OR_ANON_KEY>"

   flutter build appbundle --release --no-pub `
     --dart-define=APP_ENV=production `
     --dart-define=SUPABASE_URL="https://qhffrpqgsjvvqjetfenc.supabase.co" `
     --dart-define=SUPABASE_ANON_KEY="<PUBLISHABLE_OR_ANON_KEY>"
   ```
3. Verify SHA-256 hashes of `app-release.apk` and `app-release.aab` before upload.

## 2. Authentication Configuration
- **Active Provider**: Supabase Email/Password (`SUPABASE_URL` + `SUPABASE_ANON_KEY` via `--dart-define`).
- **Google Sign-In**: `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`.
- **Firebase Authentication**: Not used.

## 3. Notification Scheduler (`pg_cron`)
- Hosted Supabase `pg_cron` (`v1.6.4`) runs daily at `5 0 * * *` UTC.
- Verify execution via `cron.job_run_details` and `public.automation_runs`.

## 4. Rollback & Emergency Response
- **App Rollback**: Halt Play Store staged rollout or promote previous AAB versionCode.
- **Database Rollback**: Never run `supabase db reset` on production. Apply a forward-fix migration (`040+`) if a schema/RPC hotfix is needed, and re-run all 26 `supabase/tests/*.sql` suites before resuming traffic.
- **Auth Incident**: Revoke compromised user sessions via Supabase Auth Dashboard; rotate anon/publishable keys only with coordinated app release.
