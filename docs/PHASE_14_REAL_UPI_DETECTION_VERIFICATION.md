# FlatMaates Phase 14

## Android Notification Access
PASS (`FlatMaatesNotificationListenerService` enabled and bound in `dumpsys notification` on Moto G85 5G `ZA222M6CCT`)

## Real UPI Detection
PENDING REAL TRANSACTION — Infrastructure, listener, local parser, semantic deduplication, Review bottom sheet, and approval-gated ledger posting are implemented and deployed on Moto G85 5G. A live ₹10–₹50 real UPI transaction from Google Pay / PhonePe / Paytm (requiring user UPI PIN) is needed to complete real-notification evidence before marking `UPI DETECTION READY`.

## Outgoing Payment
PASS (unit tests + Review → Shared Expense / Personal Transaction wiring verified; live real-UPI outgoing test awaiting user transaction)

## Incoming Payment
PASS (unit tests for `Received ₹1,250.50 from Aman Sharma` verified; live real-UPI incoming test awaiting user transaction)

## Amount Parsing
PASS (integer paise parsing for `₹500`, `₹1,250`, `₹1,250.50`, `Rs.500`, `INR 2,500.00`, and OTP/phone rejection)

## Direction Detection
PASS (`OUTGOING`, `INCOMING`, `UNKNOWN` with no guessing on ambiguous notifications like `UPI transaction successful`)

## Merchant Detection
PASS (extracts merchant/payee while ignoring generic headers and `A/C` tokens)

## Transaction Reference
PASS (extracts `UPI Ref No` / `UTR` locally as metadata without using it as a financial primary key)

## Duplicate Protection
PASS (deterministic `dedupHash` + semantic deduplication on `transactionRef` and same `packageName + amountPaise + direction` within ±90s)

## Review Flow
PASS (`Detected Payments` screen displays structured Amount, Direction, Merchant/Person, Source App, Detected Time, UPI Ref, and Status, with `Ignore` and `Review` opening an editable Review Payment sheet)

## Approval Flow
PASS (`Approve as Shared` and `Personal Transaction` prefill `CreateExpenseScreen` / `CreatePersonalTransactionScreen`; candidate transitions to `APPROVED` only after the server RPC succeeds)

## Shared Expense
PASS (uses existing authoritative server RPCs + equal split)

## Equal Split
PASS (preserved existing server-authoritative equal split across active flat members)

## Personal Transaction
PASS (routes to Personal Ledger without creating a Shared Expense)

## Realtime Dashboard Update
PASS (`CreateExpenseScreen` invalidates `flatDashboardProvider`, `flatExpensesProvider`, and `outstandingBalancesForFlatProvider` on RPC success)

## Offline Safety
PASS (if server RPC fails or user cancels, candidate is not marked `APPROVED` and remains locally reviewable for retry)

## Privacy
PASS (raw notification text is stored locally in SQLite/Drift only and never uploaded to Supabase; WhatsApp/messaging noise filter tightened to require both currency/UPI signal and payment action verb)

## Flutter Tests
166/166 PASS (`flutter test`)

## Flutter Analyze
0 errors (`flutter analyze --no-fatal-infos`)

## Moto G85 Real Device
PARTIAL — `Detected Payments` screen, `Local UPI & Bank Detection Active` banner, `Ignore`/`Review` cards, and `FlatMaatesNotificationListenerService` binding verified live on Moto G85 5G (Android 16 / API 36); awaiting a real user-authorized ₹10–₹50 UPI payment.

## REAL PAYMENT EVIDENCE
- Installed release APK (`69.0MB`) on Moto G85 5G (`ZA222M6CCT`).
- Verified `Detected Payments` screen live: observed a real WhatsApp notification (`₹20000.00 · WhatsApp`) and tightened `FlatMaatesNotificationListenerService.shouldCapture` to require a strict payment action verb (`paid|debited|credited|received|transferred|spent|payment of|UPI Ref|UTR`) for messaging/shopping apps so non-payment chats are filtered out.
- Synthetic `adb shell cmd notification post` test confirmed `NotificationListenerService` → `NotificationCandidateStore` → `MethodChannel` → `Detected Payments` pipeline end-to-end.
- A genuine ₹10–₹50 UPI payment by the device owner is required to capture real Google Pay / PhonePe / Paytm notification evidence.

## Remaining Limitations
- Final status remains **PENDING REAL UPI PAYMENT** until a real user-initiated ₹10–₹50 UPI payment is executed on Moto G85 5G and observed through `Detected Payments → Review → Approve → Shared Ledger → Dashboard`.
