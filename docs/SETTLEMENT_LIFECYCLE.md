# Settlement Lifecycle — FlatMaates

## 1. Core Rule

Opening a UPI application or initiating a payment intent must **never** automatically mark a settlement as paid or settled.

---

## 2. State Machine

```text
PENDING
    ↓
PAYMENT_INITIATED
    ↓
CONFIRMING
    ↓
SETTLED
```

### Exception States
- `FAILED`: Payment attempt failed or timed out. Can be retried (`PENDING`).
- `DISPUTED`: Payee or payer disputes the transfer; requires manual resolution.
- `CANCELLED`: Settlement cancelled before completion.

---

## 3. Ledger & Audit Impact

- Only transitioning to `SETTLED` (after confirmation) records a settlement `ledger_entries` impact and updates derived member balances.
- State transitions emit `SETTLEMENT_CREATED` and `SETTLEMENT_CONFIRMED` entries in `audit_logs`.
