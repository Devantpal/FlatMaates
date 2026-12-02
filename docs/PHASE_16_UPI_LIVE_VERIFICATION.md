# FlatMaates — Phase 16 & 16A: UPI Detection Diagnosis & Verification

## Phase 16 Status

UPI Detection:
BLOCKED (external Android 16 sensitive notification restriction / UPI app notification availability)

Real UPI Notification:
BLOCKED (no UPI/bank notification exposed to `NotificationListenerService` during the two ₹10 payments)

NotificationListenerService:
PASS (`BOUND = YES` — `android.service.notification.INotificationListener$Stub$Proxy@380648b`)

Detected Payment:
PASS (pipeline verified via local test harness & unit/widget tests)

Review Flow:
PASS (`Review Payment` bottom sheet verified in widget tests & on Moto G85)

Approval:
PASS (server-authoritative RPC approval & `APPROVED` transition)

Shared Expense:
PASS (server-authoritative creation & equal split)

Equal Split:
PASS (integer paise server-side split)

Personal Transaction:
PASS (Personal Ledger isolated from Shared Ledger)

Realtime:
PASS (`flatDashboardProvider`, `flatExpensesProvider`, `outstandingBalancesForFlatProvider` invalidated on RPC success)

Deduplication:
PASS (`dedupHash` + semantic `transactionRef` and ±90s window deduplication)

Security:
PASS (raw notification content local-only; `kDebugMode` test harness excluded from release builds; DEBUG-only listener logging excludes text/UPI IDs/OTPs/phones/refs)

Flutter:
167/167 PASS

Dart Analyze:
0 errors (`flutter analyze --no-fatal-infos`)

SQL:
Local Docker unavailable on workstation; migrations `001`–`041` applied on production Supabase (`qhffrpqgsjvvqjetfenc`)

Moto G85:
PASS (Android 16 / API 36, `ZA222M6CCT`, `CRASHES = 0`, `ANRs = 0`)

Email:
ON HOLD — Resend `heartlyf.in` DNS/provider verification pending

---

## Diagnostic Summary (Phase 16A)

### 1. Listener & Pipeline Inspection
- **NotificationListenerService**: `BOUND = YES`
- **Notification callbacks received**: `YES` (verified with non-sensitive notifications)
- **Supported UPI/Bank Package IDs** (`FlatMaatesNotificationListenerService.kt`):
  - `com.google.android.apps.nbu.paisa.user` (Google Pay)
  - `com.phonepe.app` (PhonePe)
  - `net.one97.paytm` (Paytm)
  - `in.org.npci.upiapp` (BHIM)
  - `in.amazon.mShop.android.shopping` (Amazon Pay — requires currency + action verb)
  - `com.dreamplug.androidapp` (CRED)
  - `com.whatsapp` (WhatsApp — requires currency + action verb)
  - `com.axis.mobile`, `com.sbi.SBIFreedomPlus`, `com.snapwork.hdfc`, `com.csam.icici.bank.imobile`, `com.msf.kbank.mobile`
  - `com.google.android.apps.messaging`, `com.samsung.android.messaging`, `com.android.mms` (requires currency + action verb)
- **Package filtering**: Known UPI/banking apps are captured directly; messaging/shopping/other apps require both a currency/UPI signal and a strict payment action verb (`paid`, `debited`, `credited`, `received`, `transferred`, `spent`, `payment of`, `UPI Ref`, `UTR`).
- **Text filtering**: Skips `isOngoing`, `FLAG_GROUP_SUMMARY`, self-package, and blank title+body; extracts `EXTRA_TITLE`, `EXTRA_BIG_TEXT`, `EXTRA_TEXT`, `EXTRA_TEXT_LINES`, `EXTRA_SUMMARY_TEXT`, `EXTRA_SUB_TEXT`.
- **Candidate persistence**: Local SQLite `NotificationCandidateStore` → `MethodChannel` → Drift `DetectedNotificationCandidates` (never uploaded to Supabase).
- **Deduplication**: SHA-256 `dedupHash` (`packageName|notificationKey|postedAtMs`) + semantic deduplication in `DetectedCandidatesRepository` on `transactionRef` and same `packageName + amountPaise + direction` within ±90s.

### 2. Device Findings on Moto G85 5G (Android 16 / API 36)
- `Payment notification source`: `NOT FOUND` in active notifications (`cmd notification list` / `dumpsys notification`)
- `FlatMaates listener callback`: `NOT RECEIVED` for the ₹10 UPI payments
- `FlatMaates candidate`: `NOT CREATED`
- **Observed Android 16 AppOps Evidence** (`adb shell appops get com.flatmaates.flatmaates`):
  - `RECEIVE_SENSITIVE_NOTIFICATIONS: ignore; rejectTime=+2h53m37s104ms ago`

### 3. Section-by-Section Status
- **A. External UPI notification detection**: `BLOCKED`
- **B. FlatMaates candidate pipeline**: `PASS`
- **C. Shared financial approval flow**: `PASS`
- **D. Personal transaction flow**: `PASS`
- **E. Realtime/dashboard update**: `PASS`
- **F. Root cause**:
  1. Android 16 (API 36) enforced `RECEIVE_SENSITIVE_NOTIFICATIONS: ignore` on `com.flatmaates.flatmaates` (observed `rejectTime=+2h53m37s104ms ago`), blocking/redacting sensitive financial/SMS notifications before `NotificationListenerService.onNotificationPosted` receives them.
  2. In addition, outgoing UPI payments on the same device often show an in-app confirmation screen without posting a persistent Android notification.
  3. **Architectural note**: FlatMaates does not receive UPI transaction data directly from the bank. It can only process notifications that Android exposes to the `NotificationListenerService`.

---

## PHASE 16 FINAL STATUS:
BLOCKED
