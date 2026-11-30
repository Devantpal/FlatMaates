import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/flat_cache_tables.dart';
import 'tables/sync_outbox_table.dart';

part 'database.g.dart';

/// Local SQLite database managed by Drift.
///
/// Role in FlatMaates architecture:
/// - Offline cache ([CachedFlats], [CachedFlatMembers])
/// - Local working state
/// - Pending sync operations ([SyncOutbox])
/// - Local payment detection data (future phase)
///
/// PostgreSQL (via Supabase) remains the authoritative source of truth.
@DriftDatabase(
  tables: [
    SyncOutbox,
    CachedFlats,
    CachedFlatMembers,
    CachedRecurringBills,
    CachedBillInstances,
    CachedPaymentEvents,
    CachedExpenseDrafts,
    CachedExpenses,
    CachedExpenseSplits,
    CachedLedgerEntries,
    CachedMemberBalances,
    CachedSettlements,
    CachedMemberOutstandingBalances,
    CachedMonthlyStatements,
    CachedStatementDeliveries,
    CachedPersonalTransactions,
    CachedPersonalBalances,
    CachedPersonalRepayments,
    CachedPersonalOutstandingBalances,
    CachedNotifications,
    DetectedNotificationCandidates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 19;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(cachedFlats);
            await m.createTable(cachedFlatMembers);
          }
          if (from < 3) {
            await m.createTable(cachedRecurringBills);
          }
          if (from < 4) {
            await m.createTable(cachedBillInstances);
          }
          if (from < 5) {
            await m.createTable(cachedPaymentEvents);
          }
          if (from < 6) {
            await m.createTable(cachedExpenseDrafts);
          }
          if (from < 7) {
            await m.createTable(cachedExpenses);
          }
          if (from < 8) {
            await m.createTable(cachedExpenseSplits);
          }
          if (from < 9) {
            await m.createTable(cachedLedgerEntries);
          }
          if (from < 10) {
            await m.createTable(cachedMemberBalances);
          }
          if (from < 11) {
            await m.createTable(cachedSettlements);
          }
          if (from < 12) {
            await m.createTable(cachedMemberOutstandingBalances);
          }
          if (from < 13) {
            await m.createTable(cachedMonthlyStatements);
          }
          if (from < 14) {
            await m.createTable(cachedStatementDeliveries);
          }
          if (from < 15) {
            await m.createTable(cachedPersonalTransactions);
          }
          if (from < 16) {
            await m.createTable(cachedPersonalBalances);
          }
          if (from < 17) {
            await m.createTable(cachedPersonalRepayments);
            await m.createTable(cachedPersonalOutstandingBalances);
          }
          if (from < 18) {
            await m.createTable(cachedNotifications);
          }
          if (from < 19) {
            await m.createTable(detectedNotificationCandidates);
          }
        },
      );

  /// Clears all user-scoped cached tables and pending sync outbox on sign-out
  /// so switching accounts cannot leak another user's cached financial data.
  Future<void> clearUserCaches() async {
    await transaction(() async {
      await delete(syncOutbox).go();
      await delete(cachedNotifications).go();
      await delete(cachedPersonalOutstandingBalances).go();
      await delete(cachedPersonalRepayments).go();
      await delete(cachedPersonalBalances).go();
      await delete(cachedPersonalTransactions).go();
      await delete(cachedStatementDeliveries).go();
      await delete(cachedMonthlyStatements).go();
      await delete(cachedMemberOutstandingBalances).go();
      await delete(cachedSettlements).go();
      await delete(cachedMemberBalances).go();
      await delete(cachedLedgerEntries).go();
      await delete(cachedExpenseSplits).go();
      await delete(cachedExpenses).go();
      await delete(cachedExpenseDrafts).go();
      await delete(cachedPaymentEvents).go();
      await delete(cachedBillInstances).go();
      await delete(cachedRecurringBills).go();
      await delete(cachedFlatMembers).go();
      await delete(cachedFlats).go();
    });
  }

  static LazyDatabase _openConnection() {
    return LazyDatabase(() async {
      final dbFolder = await getApplicationDocumentsDirectory();
      final file = File(p.join(dbFolder.path, 'flatmaates.sqlite'));
      return NativeDatabase.createInBackground(file);
    });
  }
}
