import '../../../core/result/result.dart';
import '../domain/ledger_entry.dart';

/// Repository contract for immutable Ledger Entries (Phase 3.7).
abstract interface class LedgerEntriesRepository {
  Future<Result<List<LedgerEntry>>> getLedgerEntriesForExpense(String expenseId);

  Future<Result<List<LedgerEntry>>> getLedgerEntriesForFlat(String flatId);

  Future<Result<List<LedgerEntry>>> createLedgerEntriesFromExpense(
    String expenseId,
  );
}
