# Expense Lifecycle — FlatMaates

## 1. Core Rule

A detected payment must **never** automatically become an official financial ledger entry. Every detected payment goes through explicit review and approval.

---

## 2. State Machine

```text
DETECTED
    ↓
NEEDS_REVIEW
    ↓
    ├── PERSONAL   (terminal: excluded from flat ledger)
    ├── IGNORED    (terminal: dismissed by user)
    └── FLAT
           ↓
       APPROVED
           ↓
        POSTED     (writes immutable ledger_entries)
           ↓
         OPEN      (included in active balance)
           ↓
        SETTLED    (all associated period obligations reconciled)
```

### Reversal / Cancellation States
- `VOIDED`: An approved/posted expense that was later invalidated. Generates compensating reversal `ledger_entries` and an `EXPENSE_VOIDED` audit log entry. Records are never hard-deleted.

---

## 3. Manual vs. Detected Flow

- **Detected Payment**: Enters at `DETECTED → NEEDS_REVIEW` as a local `payment_event` / `expense_draft`.
- **Manual Expense**: Created by a flat member directly into `FLAT → APPROVED` (or `NEEDS_REVIEW` if flat policy requires co-member approval) before `POSTED`.
