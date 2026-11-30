import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/ledger/data/ledger_entries_repository.dart';
import 'package:flatmaates/features/ledger/domain/ledger_entry.dart';
import 'package:flatmaates/features/ledger/presentation/providers/ledger_entries_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ignore: depend_on_referenced_packages
import 'package:flutter_test/flutter_test.dart';

class _FakeLedgerEntriesRepo implements LedgerEntriesRepository {
  final Map<String, List<LedgerEntry>> _store = {};
  bool simulateRpcFailure = false;

  @override
  Future<Result<List<LedgerEntry>>> getLedgerEntriesForExpense(
    String expenseId,
  ) async =>
      Success<List<LedgerEntry>>(_store[expenseId] ?? const []);

  @override
  Future<Result<List<LedgerEntry>>> getLedgerEntriesForFlat(
    String flatId,
  ) async =>
      Success<List<LedgerEntry>>(
        _store.values.expand((e) => e).where((e) => e.flatId == flatId).toList(),
      );

  @override
  Future<Result<List<LedgerEntry>>> createLedgerEntriesFromExpense(
    String expenseId,
  ) async {
    if (simulateRpcFailure) {
      return const Failure<List<LedgerEntry>>(
        BusinessRuleError(
          userMessage: 'Split total must equal expense amount.',
          developerMessage: 'Simulated RPC validation failure',
        ),
      );
    }
    if (_store.containsKey(expenseId)) {
      return const Failure<List<LedgerEntry>>(
        ConflictError(
          userMessage: 'Ledger entries already exist for this expense.',
          developerMessage: 'Duplicate ledger generation',
        ),
      );
    }

    final now = DateTime.now().toUtc();
    // Example: Expense ₹1200 paid by Devant; splits Devant ₹400, A ₹400, B ₹400
    final entries = [
      LedgerEntry(
        id: 'le-1',
        flatId: 'flat-1',
        expenseId: expenseId,
        memberId: 'm-devant',
        entryType: LedgerEntryType.credit,
        amountPaise: 120000,
        sourceSplitId: null,
        createdBy: 'u-devant',
        createdAt: now,
        updatedAt: now,
      ),
      LedgerEntry(
        id: 'le-2',
        flatId: 'flat-1',
        expenseId: expenseId,
        memberId: 'm-devant',
        entryType: LedgerEntryType.debit,
        amountPaise: 40000,
        sourceSplitId: 'sp-1',
        createdBy: 'u-devant',
        createdAt: now,
        updatedAt: now,
      ),
      LedgerEntry(
        id: 'le-3',
        flatId: 'flat-1',
        expenseId: expenseId,
        memberId: 'm-a',
        entryType: LedgerEntryType.debit,
        amountPaise: 40000,
        sourceSplitId: 'sp-2',
        createdBy: 'u-devant',
        createdAt: now,
        updatedAt: now,
      ),
      LedgerEntry(
        id: 'le-4',
        flatId: 'flat-1',
        expenseId: expenseId,
        memberId: 'm-b',
        entryType: LedgerEntryType.debit,
        amountPaise: 40000,
        sourceSplitId: 'sp-3',
        createdBy: 'u-devant',
        createdAt: now,
        updatedAt: now,
      ),
    ];
    _store[expenseId] = entries;
    return Success<List<LedgerEntry>>(entries);
  }
}

void main() {
  group('LedgerEntryType & LedgerEntry', () {
    test('maps valid and invalid DB enum values and computes signedPaise', () {
      expect(LedgerEntryType.fromDbValue('CREDIT').valueOrNull, LedgerEntryType.credit);
      expect(LedgerEntryType.fromDbValue('DEBIT').valueOrNull, LedgerEntryType.debit);
      expect(LedgerEntryType.fromDbValue('OTHER').isFailure, isTrue);

      final now = DateTime.now().toUtc();
      final credit = LedgerEntry(
        id: '1',
        flatId: 'f1',
        expenseId: 'e1',
        memberId: 'm1',
        entryType: LedgerEntryType.credit,
        amountPaise: 120000,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      );
      final debit = LedgerEntry(
        id: '2',
        flatId: 'f1',
        expenseId: 'e1',
        memberId: 'm1',
        entryType: LedgerEntryType.debit,
        amountPaise: 40000,
        sourceSplitId: 's1',
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      );
      expect(credit.signedPaise, 120000);
      expect(debit.signedPaise, -40000);
      expect(credit.signedPaise + debit.signedPaise, 80000);
    });
  });

  group('LedgerEntriesController', () {
    test('generates two-sided zero-sum ledger entries and prevents duplicates', () async {
      final repo = _FakeLedgerEntriesRepo();
      final container = ProviderContainer(
        overrides: [ledgerEntriesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(ledgerEntriesControllerProvider.notifier);

      // RPC failure leaves no entries
      repo.simulateRpcFailure = true;
      final failed = await ctrl.generateFromExpense(
        flatId: 'flat-1',
        expenseId: 'exp-1',
      );
      expect(failed, isNull);
      expect(container.read(ledgerEntriesControllerProvider).failure, isA<BusinessRuleError>());

      // Valid generation
      repo.simulateRpcFailure = false;
      final created = await ctrl.generateFromExpense(
        flatId: 'flat-1',
        expenseId: 'exp-1',
      );
      expect(created, hasLength(4));
      final netSum = created!.fold<int>(0, (sum, e) => sum + e.signedPaise);
      expect(netSum, 0);

      // Duplicate generation fails
      final dup = await ctrl.generateFromExpense(
        flatId: 'flat-1',
        expenseId: 'exp-1',
      );
      expect(dup, isNull);
      expect(container.read(ledgerEntriesControllerProvider).failure, isA<ConflictError>());
    });
  });
}
