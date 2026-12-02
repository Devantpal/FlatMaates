# FlatMaates — Phase 19 Local Transaction Detection Specification

## Architecture & Privacy
All notification intake, filtering, parsing, confidence scoring, and deduplication run **100% locally on-device**. Raw notification/SMS text is never uploaded to Supabase.

## Supported Sources & Explicit Blocklist
- **UPI Apps**: Google Pay, PhonePe, Paytm, BHIM, Amazon Pay, CRED
- **Bank Apps**: SBI YONO, HDFC Bank, ICICI iMobile, Axis Mobile, Kotak
- **SMS Apps (Bank/UPI SMS)**: Google Messages, Samsung Messages, AOSP Messages, Motorola Messaging
- **Supported E-Commerce**: Blinkit, Swiggy, Flipkart, Zomato, Zepto (payment/refund events only; order-placed/confirmed/shipped/delivered without payment settlement are rejected)
- **Messaging**: WhatsApp / WhatsApp Business (requires strict transaction verb + amount/currency)
- **Explicitly Blocked**: `com.truecaller`, `com.truecaller.debug`, dialers, system UI, social media, and all unknown packages (precision over recall).

## Amount, Direction & Reference Extraction
- **Reference Sanitization**: Strips `UPI Ref`, `UTR`, `Refno`, and `A/C <digits>` tokens before numeric extraction so 12-digit references (e.g. `633622135084`) are never parsed as amounts.
- **Extraction Priority**:
  1. Currency symbol (`₹400`, `₹400.00`)
  2. Currency code (`INR 400.00`, `Rs. 400`)
  3. Transaction verb + amount (`debited by 400.00` -> `40000` paise, `credited with 500.00` -> `50000` paise)
- **Direction**: `DEBIT` (`outgoing`) vs `CREDIT` (`incoming`, including `Refund ₹250 credited`).
- **Confidence Scoring (0–100)**: Known source (+30), strong transaction phrase (+25), extracted amount (+20, else -30), direction (+15), reference (+10), merchant/payee (+5). Only candidates with `score >= 60` and non-rejected status are displayed.
- **Logical Deduplication**: Merges duplicate alerts (e.g., Bank SMS + UPI app) using `ref:<direction>:<amount>:<ref>` when a reference ID is present, or a 5-minute `(direction, amount, entity)` bucket otherwise.

## Known Limitations
- Supports the configured financial/SMS/merchant package allowlist and standard Indian bank/UPI formats; unknown apps and non-standard formats safely remain undetected rather than generating false positives.
