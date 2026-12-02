# FlatMaates — Phase 19 Personal Ledger Accounting Specification

## Per-Counterparty Obligation Model
Implemented in [personal_counterparty_calculator.dart](file:///p:/Project%2010_FlatMaates/lib/features/personal_ledger/domain/personal_counterparty_calculator.dart) and [personal_ledger_screen.dart](file:///p:/Project%2010_FlatMaates/lib/features/personal_ledger/presentation/personal_ledger_screen.dart).

- **No Cross-Counterparty Netting**:
  - `You → Rahul ₹250` and `Amit → You ₹250` are tracked independently per `(currentMemberId, counterpartyId)` pair.
  - Summary metrics display:
    - `Owed To Me`: `₹250`
    - `I Owe`: `₹250`
    - `Total Given`: `₹250`
    - `Total Received`: `₹250`
    - `Net Position`: `₹0` (while preserving both ₹250 obligations in `Outstanding by Person`)
- **Immutable Repayments**:
  - Recording `Rahul → You ₹250` creates a new `PersonalRepayment` record that reduces Rahul's outstanding balance to `₹0` without mutating the original `PersonalTransaction`.
- **Complete Personal Transaction History**:
  - Filterable across `All`, `Received`, `Paid`, `Repayments`, and `Cancelled`.
  - Displays date, time, counterparty, direction, description, amount, and status (`Recorded` / `CANCELLED`), with `View All Transactions` expansion.
