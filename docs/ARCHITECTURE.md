# Architecture — FlatMaates

## 1. Architectural Principles

1. **Clean Architecture & Feature-First Organization**: Code is organized by business feature (`auth`, `flat`, `members`, `presence`, `expenses`, `bills`, `payment_detection`, `review_queue`, `balances`, `settlements`, `statements`, `settings`), each split into `data/`, `domain/`, and `presentation/`.
2. **Strict Dependency Direction**: `Presentation → Domain → Data`. UI widgets never import Drift tables or issue Supabase queries directly.
3. **MVVM + Unidirectional Data Flow**: Riverpod providers/notifiers expose immutable state to Material 3 views.
4. **Server-Authoritative Financial Truth**: PostgreSQL (via Supabase) is the single source of truth. SQLite (Drift) is an offline cache, local working state, and outbox queue.
5. **Explicit State Machines**: Expense, settlement, membership, and presence lifecycles are modeled as explicit, validated domain models.
6. **Minimal Dependencies**: Only essential, well-maintained packages are included.

---

## 2. Authentication & Routing Flow (Phase 1)

```text
Supabase Auth (authStateChanges)
    ↓
SupabaseAuthRepository (maps AuthException/SocketException -> AppFailure)
    ↓
authStateStreamProvider + authControllerProvider (Riverpod)
    ↓
routerProvider (GoRouter refreshListenable + redirect guard)
    ↓
Splash (/splash) ──▶ Authenticated? ──▶ YES: Home (/)
                         │
                         └── NO: Login (/login) ◀──▶ Register (/register)
```

---

## 3. Project Directory Structure

```text
lib/
├── app/
│   ├── app.dart                 # Root MaterialApp.router
│   ├── router.dart              # go_router with auth guard & redirects
│   ├── theme/                   # Material 3 light/dark themes
│   └── bootstrap/               # App initialization & Riverpod providers
├── core/
│   ├── constants/               # Environment config (dev/staging/prod)
│   ├── errors/                  # Sealed AppFailure hierarchy
│   ├── network/                 # Connectivity abstraction
│   ├── result/                  # Result<T> (Success / Failure)
│   ├── security/                # SecureStorageService wrapper
│   └── utils/                   # Money (integer paise), AppLogger
├── data/
│   ├── local/                   # Drift AppDatabase + SyncOutbox table
│   └── remote/                  # SupabaseService + remote services
└── features/
    ├── auth/                    # AuthUser, AuthRepository, AuthValidators, Login/Register UI
    ├── flat/                    # Flat, FlatInvite, FlatRepository, FlatsList/Create/Detail/Invite/Join UI
    ├── members/                 # FlatRole, MembershipStatus, FlatMember, MembersRepository, FlatMembersScreen
    ├── presence/                # PresenceStatus, PresenceRange, PresenceRepository, FlatPresenceScreen
    ├── bills/                   # RecurringBill, BillInstance, repositories, Riverpod providers
    ├── payments/                # PaymentEvent, PaymentEventsRepository, providers
    ├── expenses/                # ExpenseDraft, Expense, repositories, providers
    ├── expense_splits/          # ExpenseSplit, atomic RPC repository, providers
    ├── ledger/                  # Immutable LedgerEntry, RPC repository, providers
    ├── balance/                 # Derived MemberBalance, read-only repository, providers
    └── ...                      # Future feature scaffolds
supabase/
├── migrations/                  # 001_extensions.sql .. 039_dashboard_v2_and_realtime.sql
└── tests/                       # rls_security_test.sql .. phase11_accounting_and_utilities_test.sql
```

## 4. Phase 11 Additions
- **Realtime Sync (`lib/core/realtime/flat_realtime_sync.dart`)**: `flatRealtimeSyncProvider(flatId)` subscribes to `supabase_realtime` changes scoped by user + active flat, debouncing (250ms) invalidation of authoritative Riverpod providers. PostgreSQL remains the sole financial source of truth.
- **Atomic Equal-Split & Utilities (`038`–`039`)**: `create_manual_expense_equal_split`, `approve_detected_expense_equal_split`, and `mark_bill_instance_paid_with_expense` RPCs create expenses, `expense_splits`, and immutable `ledger_entries` atomically in integer paise.
- **Biometric App Lock (`lib/core/security/app_lock_gate.dart`)**: `AppLockGate` wraps the authenticated app using `local_auth` (`FlutterFragmentActivity` on Android) with per-user opt-in persisted in secure storage.
