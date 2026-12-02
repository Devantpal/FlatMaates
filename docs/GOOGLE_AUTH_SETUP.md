# Google Authentication Setup — FlatMaates (Supabase OAuth)

**Current Status:** `DEFERRED — EXTERNAL GOOGLE CLOUD CONFIGURATION REQUIRED`

FlatMaates keeps its single **Supabase Auth + PostgreSQL RLS (`auth.uid()`)** identity model (no Firebase Auth, no separate Google user table). The Flutter OAuth flow (`SupabaseAuthRepository.signInWithGoogle()`), Android deep-link intent filter (`com.flatmaates.flatmaates://login-callback`), and OAuth display-name fallback (`full_name ?? name`) are implemented and verified.

---

## 1. Identifiers & Fingerprints

| Item | Value |
| --- | --- |
| Android Application ID | `com.flatmaates.flatmaates` |
| Supabase Callback URI | `https://qhffrpqgsjvvqjetfenc.supabase.co/auth/v1/callback` |
| Android App Deep-Link | `com.flatmaates.flatmaates://login-callback` |
| Debug Keystore SHA-1 | `E0:CD:4A:59:47:26:5B:11:49:52:FD:98:4C:A2:1D:1F:11:93:C3:AB` |
| Release Upload Keystore SHA-1 | `13:D9:10:FD:44:6F:C3:2C:37:17:27:EA:F3:71:9A:36:91:61:CF:6A` |
| Release Upload Keystore SHA-256 | `1B:B8:D2:87:80:57:B3:A8:83:BB:5D:1D:77:FC:02:E5:78:D5:03:06:FD:1A:B2:17:80:40:5F:43:C1:C7:4C:E3` |

*(If Google Play App Signing is enabled, also add the Google Play App Signing SHA-1 from Play Console → Release → Setup → App signing.)*

---

## 2. External Steps Required to Enable Live Google Sign-In

1. **Google Cloud Console**:
   - Configure OAuth consent screen (External, App name: `FlatMaates`, Privacy Policy & Support email).
   - Create a **Web application** OAuth 2.0 Client ID with Authorized Redirect URI:
     `https://qhffrpqgsjvvqjetfenc.supabase.co/auth/v1/callback`
   - Create **Android** OAuth 2.0 Client IDs for package `com.flatmaates.flatmaates` with the Release SHA-1 (and Debug SHA-1 for local testing).
2. **Supabase Dashboard (`qhffrpqgsjvvqjetfenc`)**:
   - Authentication → Providers → Google → Enable.
   - Paste the Web OAuth Client ID and Client Secret (never store client secrets in Flutter or Git).
   - Authentication → URL Configuration → Add `com.flatmaates.flatmaates://login-callback` to Redirect URLs.
3. **Live Device Verification**:
   - Tap `Continue with Google` on Moto G85 release build, complete OAuth consent, confirm redirect back to `com.flatmaates.flatmaates://login-callback`, and verify `public.users` + `flat_members` + RLS work identically to email/password users.
