# Product Requirements — FlatMaates

## 1. Vision & Problem Statement

Roommates living in shared flats commonly track rent, utilities, groceries, and settlements in ad-hoc WhatsApp groups or spreadsheets. This leads to missed expenses, ambiguous splits, manual calculation errors, and disputes during monthly reconciliation.

**FlatMaates** provides a structured, auditable, shared-flat financial ledger designed specifically for roommates.

---

## 2. Core Lifecycle

```text
Register → Create / Join Flat → Add Members → Configure Flat
    → Configure Rent / Electricity / Wi-Fi / Bills
    → Record or Detect Payment → Review → Approve
    → Create Official Expense → Split Expense → Update Ledger
    → Calculate Balance → Settlement → UPI Payment
    → Settlement Confirmation → Monthly Closing → Monthly Statement → Email / Share
```

### Core Philosophy

> **Detect → Review → Approve → Calculate → Settle → Report**

A detected payment must **never** automatically become an official financial ledger entry without explicit review and approval.

---

## 3. Functional Scope

### 3.1 Flat & Membership Management
- Users register and authenticate via Supabase Auth.
- Users can create a flat or join an existing flat.
- Each flat is an isolated tenant.
- Members have presence states (`ACTIVE`, `AWAY`, `LEFT`) with applicable date ranges.

### 3.2 Bills & Expenses
- **Fixed recurring bills**: Rent, Wi-Fi, Maid, Fixed Maintenance.
- **Variable recurring bills**: Electricity, Water, Gas.
- **One-time shared expenses**: Groceries, Food, Repairs, Household Purchases, Furniture.
- Recurring bill templates generate historical `bill_instances` so changing a template amount never overwrites past months.

### 3.3 Split Engine & Absence Policies
- Supported split strategies: `Equal`, `Selected Members`, `Percentage`, `Custom Amount`, `Active Members`, `Stay-Day Based`.
- Invariant: `SUM(all participant shares) == expense amount` using deterministic integer paise rounding.
- Absent-member policies are domain rules (e.g., Rent continues during absence; Groceries exclude absent members).

### 3.4 Balances & Settlements
- Balances are derived from authoritative ledger records:
  `Balance = Amount Paid - Amount Owed + Settlements Received - Settlements Made + Opening Balance + Adjustments`
- Settlements follow an explicit state machine (`PENDING → PAYMENT_INITIATED → CONFIRMING → SETTLED`, plus `FAILED`, `DISPUTED`, `CANCELLED`).
- Launching a UPI app must never automatically mark a settlement as paid.

### 3.5 Monthly Closing & Reporting
- Monthly closing locks the period's ledger and generates immutable `monthly_statements`.
- Statements are delivered/shared via `statement_deliveries` (e.g., Resend email in later phases).

---

## 4. Non-Functional Requirements

- **Financial Precision**: Strictly integer minor units (INR paise). Zero `double` usage for authoritative money.
- **Auditability**: Financial records are never permanently deleted; reversals use `VOIDED` / `CANCELLED` / `REVERSED` states and `audit_logs`.
- **Offline Resilience**: Local-first UX backed by Drift SQLite cache and `sync_outbox`.
- **Security**: PostgreSQL RLS per flat tenant; no credentials (UPI PIN, OTP, bank passwords, CVV) ever stored.
