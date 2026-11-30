# FlatMaates

**FlatMaates** is an Android-first, production-grade shared-flat financial management and expense ledger application built with Flutter, Riverpod, Drift, and Supabase (PostgreSQL).

It replaces informal WhatsApp-based roommate expense tracking with an auditable, server-authoritative financial ledger following the core philosophy:

> **Detect → Review → Approve → Calculate → Settle → Report**

---

## Current Phase

**Phase 0: Project Initialization & Engineering Foundation**

- Feature-first Clean Architecture (`app/`, `core/`, `data/`, `features/`)
- Material 3 UI foundation with `go_router` and `flutter_riverpod`
- Integer minor-unit monetary representation (`Money` in paise; zero floating-point math)
- Structured `AppFailure` error hierarchy and `Result<T>`
- Local Drift SQLite database with `sync_outbox` foundation
- Supabase client initialization via `--dart-define` environment configuration
- Comprehensive architecture, security, database, and lifecycle documentation in `docs/`

---

## Technology Stack

| Layer | Technology |
| :--- | :--- |
| Mobile | Flutter (Dart, Android-first, Material 3) |
| State Management | Riverpod (`flutter_riverpod`) |
| Navigation | `go_router` |
| Local Database | SQLite via Drift |
| Backend & Auth | Supabase (Auth, PostgreSQL, Edge Functions, Cron) |
| Authorization | PostgreSQL Row Level Security (RLS) |
| Email (Future) | Resend |
| Push (Future) | Firebase Cloud Messaging (FCM) |

---

## Environment Configuration

Never hardcode Supabase URLs, keys, or secrets in source code. Inject configuration at build/run time using `--dart-define`:

```bash
flutter run \
  --dart-define=APP_ENV=development \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Supported `APP_ENV` values: `development`, `staging`, `production`. See `.env.example`.

---

## Verification

```bash
flutter analyze
flutter test
```

---

## Documentation

- [Product Requirements](docs/PRODUCT_REQUIREMENTS.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Domain Model](docs/DOMAIN_MODEL.md)
- [Database Architecture](docs/DATABASE_ARCHITECTURE.md)
- [Security](docs/SECURITY.md)
- [Expense Lifecycle](docs/EXPENSE_LIFECYCLE.md)
- [Settlement Lifecycle](docs/SETTLEMENT_LIFECYCLE.md)
- [Sync Architecture](docs/SYNC_ARCHITECTURE.md)
- [Testing Strategy](docs/TESTING_STRATEGY.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
