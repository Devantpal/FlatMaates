import 'package:drift/drift.dart';

/// Outbox table for local-first pending mutations destined for Supabase.
///
/// Follows the outbox pattern: local mutations are recorded here before
/// being pushed to the authoritative PostgreSQL backend.
class SyncOutbox extends Table {
  TextColumn get id => text()();
  TextColumn get operation => text()();
  TextColumn get entity => text()();
  TextColumn get entityId => text()();
  TextColumn get payload => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
