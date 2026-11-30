# Sync Architecture — FlatMaates

## 1. Local-First UX with Server-Authoritative Accounting

```text
UI → Repository → Drift (SQLite) → Sync Manager → Supabase (PostgreSQL)
```

- **Drift (SQLite)** provides instant local reads, offline working state, and pending mutation persistence.
- **PostgreSQL** is the authoritative financial source of truth. Local SQLite never overrides server-validated financial balances or closed statements.

---

## 2. Outbox Pattern (`sync_outbox`)

Pending local mutations are enqueued into the Drift `sync_outbox` table (`lib/data/local/tables/sync_outbox_table.dart`):

| Column | Type | Description |
| :--- | :--- | :--- |
| `id` | `TEXT (PK)` | Unique outbox item ID (UUID) |
| `operation` | `TEXT` | Operation type (`CREATE`, `UPDATE`, `TRANSITION`) |
| `entity` | `TEXT` | Target entity name (`expense_draft`, `settlement`, etc.) |
| `entity_id` | `TEXT` | Target record ID |
| `payload` | `TEXT` | JSON-serialized mutation payload |
| `status` | `TEXT` | `pending`, `in_flight`, `synced`, `failed` |
| `retry_count` | `INTEGER` | Number of sync attempts |
| `created_at` | `DATETIME` | Enqueue timestamp |

---

## 3. Phase 0 Scope

In Phase 0, the `SyncOutbox` table and `AppDatabase` foundation are established. Background sync workers and conflict resolution will be implemented in later phases.
