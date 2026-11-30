import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/expense_splits/domain/expense_split_models.dart';
import 'package:flatmaates/features/expense_splits/domain/expense_splits_repository.dart';
import 'package:flatmaates/features/expense_splits/presentation/expense_splits_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeExpenseSplitsRepo implements ExpenseSplitsRepository {
  final Map<String, List<ExpenseSplit>> _store = {};
  bool simulateRpcFailure = false;

  @override
  Future<Result<List<ExpenseSplit>>> getSplitsForExpense(String expenseId) async =>
      Success<List<ExpenseSplit>>(_store[expenseId] ?? const []);

  @override
  Future<Result<List<ExpenseSplit>>> createExpenseSplits({
    required String expenseId,
    required Money expectedExpenseAmount,
    required List<ExpenseSplitAllocation> allocations,
  }) async {
    final check = ExpenseSplitValidators.validateAllocations(
      expectedTotal: expectedExpenseAmount,
      allocations: allocations,
    );
    if (check.isFailure) return Failure<List<ExpenseSplit>>(check.failureOrNull!);

    if (simulateRpcFailure) {
      return const Failure<List<ExpenseSplit>>(
        AuthorizationError(
          userMessage: 'Member does not belong to this flat.',
          developerMessage: 'Simulated RPC failure (atomic rollback)',
        ),
      );
    }

    final now = DateTime.now().toUtc();
    final created = [
      for (var i = 0; i < allocations.length; i++)
        ExpenseSplit(
          id: 'split-$i',
          expenseId: expenseId,
          flatId: 'flat-1',
          memberId: allocations[i].memberId,
          amount: allocations[i].amount,
          createdBy: 'u-owner',
          createdAt: now,
          updatedAt: now,
        ),
    ];
    _store[expenseId] = created;
    return Success<List<ExpenseSplit>>(created);
  }
}

void main() {
  group('ExpenseSplitValidators', () {
    test('accepts exact total and rejects under-allocation, over-allocation, zero, and duplicate members', () {
      const total = Money.fromPaise(120000);

      // Exact total: 40000 + 40000 + 40000 = 120000
      expect(
        ExpenseSplitValidators.validateAllocations(
          expectedTotal: total,
          allocations: const [
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(40000)),
            ExpenseSplitAllocation(memberId: 'm2', amount: Money.fromPaise(40000)),
            ExpenseSplitAllocation(memberId: 'm3', amount: Money.fromPaise(40000)),
          ],
        ).isSuccess,
        isTrue,
      );

      // Under-allocation: 40000 + 40000 = 80000
      expect(
        ExpenseSplitValidators.validateAllocations(
          expectedTotal: total,
          allocations: const [
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(40000)),
            ExpenseSplitAllocation(memberId: 'm2', amount: Money.fromPaise(40000)),
          ],
        ).failureOrNull,
        isA<BusinessRuleError>(),
      );

      // Over-allocation: 40000 + 40000 + 50000 = 130000
      expect(
        ExpenseSplitValidators.validateAllocations(
          expectedTotal: total,
          allocations: const [
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(40000)),
            ExpenseSplitAllocation(memberId: 'm2', amount: Money.fromPaise(40000)),
            ExpenseSplitAllocation(memberId: 'm3', amount: Money.fromPaise(50000)),
          ],
        ).failureOrNull,
        isA<BusinessRuleError>(),
      );

      // Duplicate member
      expect(
        ExpenseSplitValidators.validateAllocations(
          expectedTotal: total,
          allocations: const [
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(60000)),
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(60000)),
          ],
        ).failureOrNull,
        isA<ValidationError>(),
      );

      // Zero split
      expect(
        ExpenseSplitValidators.validateAllocations(
          expectedTotal: total,
          allocations: const [
            ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(120000)),
            ExpenseSplitAllocation(memberId: 'm2', amount: Money.zero),
          ],
        ).failureOrNull,
        isA<ValidationError>(),
      );
    });

    test('serializes ExpenseSplitAllocation to RPC JSON with integer paise', () {
      const alloc = ExpenseSplitAllocation(
        memberId: 'm1',
        amount: Money.fromPaise(40000),
      );
      expect(alloc.toRpcJson(), {'member_id': 'm1', 'amount_paise': 40000});
    });
  });

  group('ExpenseSplitsController', () {
    test('creates atomic splits and leaves no partial state on RPC failure', () async {
      final repo = _FakeExpenseSplitsRepo();
      final container = ProviderContainer(
        overrides: [expenseSplitsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(expenseSplitsControllerProvider.notifier);

      // Simulate RPC failure -> 0 partial splits
      repo.simulateRpcFailure = true;
      final failed = await ctrl.createSplits(
        expenseId: 'exp-1',
        expectedExpenseAmount: const Money.fromPaise(120000),
        allocations: const [
          ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(60000)),
          ExpenseSplitAllocation(memberId: 'm2', amount: Money.fromPaise(60000)),
        ],
      );
      expect(failed, isNull);
      expect(container.read(expenseSplitsControllerProvider).failure, isA<AuthorizationError>());
      expect(await container.read(expenseSplitsProvider('exp-1').future), isEmpty);

      // Succeeds when valid
      repo.simulateRpcFailure = false;
      final created = await ctrl.createSplits(
        expenseId: 'exp-1',
        expectedExpenseAmount: const Money.fromPaise(120000),
        allocations: const [
          ExpenseSplitAllocation(memberId: 'm1', amount: Money.fromPaise(40000)),
          ExpenseSplitAllocation(memberId: 'm2', amount: Money.fromPaise(40000)),
          ExpenseSplitAllocation(memberId: 'm3', amount: Money.fromPaise(40000)),
        ],
      );
      expect(created, hasLength(3));
      expect(created!.fold<int>(0, (s, e) => s + e.amount.paise), 120000);
    });
  });
}
