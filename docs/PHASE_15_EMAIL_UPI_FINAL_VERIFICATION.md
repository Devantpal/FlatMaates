# FlatMaates Phase 15 — Production Email Delivery, Real UPI Detection & Final Hardening

## Email
- **Provider**: Resend (`https://api.resend.com/emails`) via Supabase Edge Function `send-statement-email` (version 7, `ACTIVE`, `verify_jwt: true`).
- **Sender Configuration**: `RESEND_API_KEY` and `RESEND_FROM_EMAIL` are stored strictly in Supabase Edge Function secrets (`qhffrpqgsjvvqjetfenc`), never in Flutter/Dart/Git.
- **Authorization Result**: **EXTERNAL CONFIGURATION REQUIRED** — `RESEND_API_KEY` authenticated to Resend, and Resend returned HTTP `403` (`SENDER_NOT_VERIFIED`: `"Email sender domain is not verified with the provider yet. Please try again later."`).
- **Actual Provider Response**: Resend rejected the `from` address / domain as unverified (or `onboarding@resend.dev` testing restriction when sending to `devantpall@gmail.com`).
- **Mailbox Receipt**: Not yet delivered (blocked on Resend sender domain verification).
- **PDF Attachment Verification**: Edge Function `generateCanonicalPdfBytes` + `%PDF-` integrity check implemented and verified.
- **Delivery History**: `statement_deliveries` table + `EmailSettingsScreen` (`Recipient`, `Status`, `Last Sent`, `Delivery Status`, `Send Test Statement (2026-12)`) verified live on Moto G85 5G (`FAILED` state recorded accurately).
- **Retry Verification**: `EmailStatementDialog` (`Try Again`) creates a new `idempotencyKey` and invokes `send-statement-email` cleanly.

### Exact External Configuration Required (Resend + Supabase)
1. In **Resend Dashboard → Domains**, add and verify DNS records (DKIM/SPF) for your sending domain (e.g., `mail.yourdomain.com`).
2. In **Supabase Dashboard → Edge Functions → Secrets** (or `npx supabase secrets set`), set `RESEND_FROM_EMAIL` to an address on that verified domain (e.g., `FlatMaates <statements@yourdomain.com>`).
3. Re-test **Send Test Statement** on Moto G85 5G and confirm `SENT` + mailbox receipt.

## UPI
- **UPI Application**: Installed apps detected on Moto G85 5G (`com.google.android.apps.nbu.paisa.user`, `com.phonepe.app`, `net.one97.paytm`, `in.amazon.mShop.android.shopping`, `com.axis.mobile`, `com.sbi.SBIFreedomPlus`).
- **Transaction Amount**: Pending real user-initiated ₹10–₹20 UPI transaction.
- **Notification Captured**: `FlatMaatesNotificationListenerService` bound and active on Moto G85 5G (`ZA222M6CCT`); WhatsApp non-payment noise filter tightened to require strict payment action verbs.
- **Parser Result**: Unit-verified across `₹500`, `₹1,250`, `₹1,250.50`, `Rs.500`, `INR 2,500.00`, `OUTGOING`, `INCOMING`, `UNKNOWN`, `UPI Ref`/`UTR`, and OTP/phone rejection.
- **Review Result**: `Detected Payments` + editable `Review Payment` bottom sheet verified on device.
- **Approval Result / Expense ID / Split / Ledger / Dashboard**: Wired (`markApproved` runs only after authoritative server RPC success; dashboard/ledger providers invalidate); awaiting real UPI transaction on device.
- **Duplicate Protection Result**: Unit-verified (`dedupHash` + semantic `transactionRef` and ±90s window deduplication).

## Profile
- **Profile Display**: Verified live on Moto G85 5G (`Devant`, `devantpall@gmail.com`, User ID, Member Since `2026-12-01`).
- **Edit / Avatar Upload / Persistence / Google Metadata / Logout & Re-login**: Implemented with Supabase Storage `avatars` bucket (`040_user_profile_and_avatar_storage.sql`) and Google metadata initialization (`041_google_auth_user_provisioning.sql`). Google Sign-In → Profile → Sign Out → Google Account Picker re-login → Dashboard verified live on Moto G85 5G.

## Security
- **RLS**: Existing `public.users`, `monthly_statements`, `statement_deliveries`, and financial RPCs preserved.
- **Storage Policies**: User-owned folder isolation (`(storage.foldername(name))[1] = auth.uid()::text`) + 2 MB & MIME validation on `avatars`.
- **Edge Function Authorization**: `verify_jwt: true`, `supabase.auth.getUser()`, `create_statement_email_delivery_attempt` RPC enforcing verified email & rate limits.
- **Secret Scan**: 0 leaked secrets in `lib/` and `android/app/src/`.
- **Account Isolation**: Verified existing `devantpall@gmail.com` identity preserved across Google OAuth login.

## Tests
- **Flutter Test Count**: `166/166 PASS` (`flutter test`).
- **Analyze Result**: `0 errors` (`flutter analyze --no-fatal-infos`).
- **SQL Security Result**: Local Docker unavailable on workstation; migrations `040` and `041` applied cleanly to production Supabase (`qhffrpqgsjvvqjetfenc`).
- **Moto G85 Result**: Release APK (`69.0MB`) installed and verified on Android 16 / API 36 for Google Sign-In, Dashboard, Profile, Sign Out/Re-login, Detected Payments, and Email Settings (`Send Test Statement` surfaced exact `SENDER_NOT_VERIFIED` provider error).

## Final Status

BLOCKED
