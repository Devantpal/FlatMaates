# Testing Strategy — FlatMaates

## 1. Quality Gate

All code must pass before any phase is considered complete:
- `flutter analyze` → **0 issues**
- `flutter test` → **all tests passing**

---

## 2. Test Pyramid

### Unit Tests (`test/unit/`)
- **Money**: Integer paise arithmetic, INR formatting, negative values, boundary validation.
- **Core Result / Failures**: `Result<T>` fold/map behavior and `AppFailure` mapping.
- **Domain Engines (upcoming phases)**: `SplitEngine` (sum invariant, deterministic rounding), `BalanceEngine`, state machine transitions, absence policies.

### Widget Tests (`test/widget/`)
- Application boot (`FlatMaatesApp` renders with `ProviderScope`).
- `go_router` navigation and route resolution.
- Riverpod provider overrides and state rendering.

### Integration Tests (`integration_test/`)
- End-to-end flows (upcoming phases): Auth, Create/Join Flat, Create/Approve Expense, Calculate Balance, Create/Confirm Settlement.

### Database & Security Tests (upcoming phases)
- PostgreSQL RLS policy verification ensuring strict flat-tenant isolation and immutable audit logs.
