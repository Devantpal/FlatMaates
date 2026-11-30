# Domain Model — FlatMaates

## 1. Core Entities

The domain separates payment detection, expense drafting, official expenses, splits, ledger entries, and settlements into distinct concepts—never merged into a single generic transaction table.

```text
users
flats
flat_members
member_presence

recurring_bills
bill_instances

payment_events
expense_drafts

expenses
expense_splits

ledger_entries
settlements

monthly_statements
statement_deliveries

audit_logs
```

### Entity Relationship Overview

```text
USER
 │
 ▼
FLAT MEMBERSHIP (flat_members)
 │
 ▼
FLAT
 │
 ├───────────────────┐
 ▼                   ▼
MEMBER PRESENCE     RECURRING BILLS
                     │
                     ▼
                BILL INSTANCES

PAYMENT EVENT
      │
      ▼
EXPENSE DRAFT
      │
      ▼
EXPENSE ──▶ EXPENSE SPLITS ──▶ LEDGER ENTRIES ──▶ SETTLEMENTS ──▶ MONTHLY STATEMENTS

AUDIT LOGS track all critical state transitions and mutations across entities.
```

---

## 2. Value Objects & Domain Rules

### 2.1 Money
- Represented strictly in integer minor units (`int paise` for INR).
- `₹100.50` = `10050` paise.
- No `double` is permitted for authoritative monetary amounts.

### 2.2 Member Presence
- States: `ACTIVE`, `AWAY`, `LEFT` with effective date ranges.
- Absence policies are evaluated in domain rules (not UI):
  - Fixed bills (e.g., Rent) may apply to `ACTIVE` and `AWAY` members.
  - Variable/consumable expenses (e.g., Groceries) may exclude `AWAY` members.

### 2.3 SplitEngine (Central Domain Service)
- Strategies: `Equal`, `Selected Members`, `Percentage`, `Custom Amount`, `Active Members`, `Stay-Day Based`.
- Deterministic integer rounding invariant:
  `SUM(participant_shares_paise) == expense_amount_paise`

### 2.4 BalanceEngine (Derived State)
- Balances are never manually edited by the client.
- Formula:
  ```text
  Balance = Amount Paid
          - Amount Owed
          + Settlements Received
          - Settlements Made
          + Opening Balance
          + Adjustments
  ```

### 2.5 Audit Log
- Records: `actor_id`, `action`, `entity`, `entity_id`, `before_state`, `after_state`, `timestamp`.
- Standard actions: `FLAT_CREATED`, `INVITE_CREATED`, `INVITE_REVOKED`, `INVITE_USED`, `MEMBER_JOINED`, `MEMBER_REMOVED`, `MEMBER_LEFT`, `ROLE_CHANGED`, `OWNER_TRANSFERRED`, `PRESENCE_CHANGED` (Phase 2); `EXPENSE_CREATED`, `EXPENSE_EDITED`, `EXPENSE_VOIDED`, `SETTLEMENT_CREATED`, `SETTLEMENT_CONFIRMED`, `BILL_CHANGED`, `MONTH_CLOSED` (Phases 3–4).

### 2.6 Phase 2 Entities & Lifecycles
- **Invite Lifecycle (`flat_invites`)**: `ACTIVE` → `EXPIRED` | `REVOKED` | `EXHAUSTED` (SHA-256 `code_hash` only; raw code returned once on creation).
- **Membership Lifecycle (`flat_members`)**: `ACTIVE` → `LEFT` (preserves `joined_at`, `left_at`, and audit history; never hard-deleted).
- **Role Hierarchy & Ownership Transfer**: `OWNER` > `ADMIN` > `MEMBER`. `OWNER`s cannot leave/demote if they are the last `ACTIVE` `OWNER` of an `ACTIVE` flat; `transfer_flat_ownership` promotes the target `OWNER` first, verifies 2+ `ACTIVE` `OWNER`s exist, and then demotes the previous `OWNER` to `ADMIN`.
