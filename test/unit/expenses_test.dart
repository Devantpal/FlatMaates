import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_models.dart';
import 'package:flatmaates/features/expenses/domain/expenses_repository.dart';
import 'package:flatmaates/features/expenses/presentation/expenses_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeExpensesRepo implements ExpensesRepository {
  final Map<String, ExpenseDraftStatus> draftStatuses = {
    'draft-approved': ExpenseDraftStatus.approved,
    'draft-rejected': ExpenseDraftStatus.rejected,
    'draft-pending': ExpenseDraftStatus.draft,
  };
  final List<Expense> _expenses = [];

  @override
  Future<Result<Expense>> createManualExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) async {
    final now = DateTime.utc(2026, 12, 1);
    final e = Expense(
      id: 'exp-manual-${_expenses.length + 1}',
      flatId: flatId,
      createdBy: 'u-1',
      payerMemberId: payerMemberId,
      amount: amount,
      description: description,
      category: category,
      occurredAt: occurredAt ?? now,
      createdAt: now,
      updatedAt: now,
    );
    _expenses.add(e);
    return Success<Expense>(e);
  }

  @override
  Future<Result<Expense>> approveDetectedExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  }) =>
      createManualExpenseEqualSplit(
        flatId: flatId,
        amount: amount,
        description: description,
        category: category,
        payerMemberId: payerMemberId,
        splitMemberIds: splitMemberIds,
        occurredAt: occurredAt,
      );

  @override
  Future<Result<void>> cancelExpense({
    required String expenseId,
    String? reason,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<List<Expense>>> getFlatExpenses(String flatId) async =>
      Success<List<Expense>>(
        _expenses.where((e) => e.flatId == flatId).toList(),
      );

  @override
  Future<Result<Expense>> createOfficialExpenseFromApprovedDraft({
    required String draftId,
    String? payerMemberId,
  }) async {
    final status = draftStatuses[draftId];
    if (status == null) {
      return const Failure<Expense>(
        BusinessRuleError(
          userMessage: 'Expense draft not found.',
          developerMessage: 'Draft missing',
        ),
      );
    }
    if (status != ExpenseDraftStatus.approved) {
      return Failure<Expense>(
        BusinessRuleError(
          userMessage: 'Only an APPROVED draft can become an official expense.',
          developerMessage: 'Draft status is ${status.dbValue}',
        ),
      );
    }
    if (_expenses.any((e) => e.expenseDraftId == draftId)) {
      return const Failure<Expense>(
        ConflictError(
          userMessage: 'Official expense already created for this draft.',
          developerMessage: 'Duplicate expense_draft_id',
        ),
      );
    }

    final now = DateTime.now().toUtc();
    final exp = Expense(
      id: 'exp-${_expenses.length + 1}',
      flatId: 'flat-1',
      expenseDraftId: draftId,
      createdBy: 'u-owner',
      payerMemberId: payerMemberId,
      amount: Money.fromRupees(1500),
      description: 'Approved Groceries',
      category: ExpenseCategory.groceries,
      occurredAt: now.subtract(const Duration(hours: 1)),
      createdAt: now,
      updatedAt: now,
    );
    _expenses.add(exp);
    return Success<Expense>(exp);
  }

  @override
  Future<Result<Expense>> createOfficialExpense({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required DateTime occurredAt,
  }) async {
    final check = ExpenseValidators.validateCreate(
      amount: amount,
      description: description,
      occurredAt: occurredAt,
    );
    if (check.isFailure) return Failure<Expense>(check.failureOrNull!);

    if (flatId == 'flat-other') {
      return const Failure<Expense>(
        AuthorizationError(developerMessage: 'Cross-flat denied'),
      );
    }

    final now = DateTime.now().toUtc();
    final exp = Expense(
      id: 'exp-${_expenses.length + 1}',
      flatId: flatId,
      paymentEventId: paymentEventId,
      billInstanceId: billInstanceId,
      createdBy: 'u-owner',
      payerMemberId: payerMemberId,
      amount: amount,
      description: description.trim(),
      category: category,
      occurredAt: occurredAt,
      createdAt: now,
      updatedAt: now,
    );
    _expenses.add(exp);
    return Success<Expense>(exp);
  }
}

void main() {
  group('ExpenseValidators', () {
    test('validates positive amount, description length, and occurredAt', () {
      final now = DateTime.now().toUtc();
      expect(
        ExpenseValidators.validateCreate(
          amount: Money.zero,
          description: 'Milk',
          occurredAt: now,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'A',
          occurredAt: now,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'Milk & Bread',
          occurredAt: now.add(const Duration(hours: 1)),
          now: now,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'Milk & Bread',
          occurredAt: now,
          now: now,
        ).isSuccess,
        isTrue,
      );
    });
  });

  group('ExpensesController', () {
    test('converts approved draft once, blocks unapproved/rejected/duplicate, and enforces cross-flat', () async {
      final repo = _FakeExpensesRepo();
      final container = ProviderContainer(
        overrides: [expensesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(expensesControllerProvider.notifier);

      // Approved draft -> Official Expense succeeds
      final created = await ctrl.createFromApprovedDraft(
        flatId: 'flat-1',
        draftId: 'draft-approved',
      );
      expect(created, isNotNull);
      expect(created!.expenseDraftId, 'draft-approved');
      expect(created.amount.paise, 150000);

      // Duplicate conversion of same approved draft fails
      final dup = await ctrl.createFromApprovedDraft(
        flatId: 'flat-1',
        draftId: 'draft-approved',
      );
      expect(dup, isNull);
      expect(container.read(expensesControllerProvider).failure, isA<ConflictError>());

      // Rejected / unapproved draft fails
      final rej = await ctrl.createFromApprovedDraft(
        flatId: 'flat-1',
        draftId: 'draft-rejected',
      );
      expect(rej, isNull);
      expect(container.read(expensesControllerProvider).failure, isA<BusinessRuleError>());

      // Cross-flat direct create returns AuthorizationError
      final cross = await ctrl.createDirect(
        flatId: 'flat-other',
        amount: Money.fromRupees(100),
        description: 'Cross Flat',
        category: ExpenseCategory.other,
        occurredAt: DateTime.now().toUtc(),
      );
      expect(cross, isNull);
      expect(container.read(expensesControllerProvider).failure, isA<AuthorizationError>());
    });
  });
}
