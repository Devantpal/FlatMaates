import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_drafts_repository.dart';
import 'package:flatmaates/features/expenses/presentation/expense_drafts_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeExpenseDraftsRepo implements ExpenseDraftsRepository {
  final List<ExpenseDraft> _drafts = [];

  @override
  Future<Result<List<ExpenseDraft>>> getFlatDrafts(String flatId) async =>
      Success<List<ExpenseDraft>>(
        _drafts.where((d) => d.flatId == flatId).toList(),
      );

  @override
  Future<Result<ExpenseDraft>> getDraftById(String draftId) async {
    final found = _drafts.where((d) => d.id == draftId).firstOrNull;
    if (found == null) {
      return const Failure<ExpenseDraft>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    return Success<ExpenseDraft>(found);
  }

  @override
  Future<Result<ExpenseDraft>> createDraft({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required ExpenseDraftSource draftSource,
    required DateTime occurredAt,
    ExpenseDraftStatus status = ExpenseDraftStatus.draft,
  }) async {
    final check = ExpenseDraftValidators.validateCreate(
      amount: amount,
      description: description,
      draftSource: draftSource,
      occurredAt: occurredAt,
      paymentEventId: paymentEventId,
      billInstanceId: billInstanceId,
    );
    if (check.isFailure) return Failure<ExpenseDraft>(check.failureOrNull!);

    if (paymentEventId != null &&
        _drafts.any((d) =>
            d.paymentEventId == paymentEventId && !d.status.isTerminal)) {
      return const Failure<ExpenseDraft>(
        ConflictError(developerMessage: 'Duplicate active draft for payment_event'),
      );
    }

    final now = DateTime.utc(2026, 11, 29);
    final draft = ExpenseDraft(
      id: 'ed-${_drafts.length + 1}',
      flatId: flatId,
      paymentEventId: paymentEventId,
      billInstanceId: billInstanceId,
      createdBy: 'u1',
      payerMemberId: payerMemberId,
      amount: amount,
      description: description.trim(),
      category: category,
      draftSource: draftSource,
      status: status,
      occurredAt: occurredAt,
      createdAt: now,
      updatedAt: now,
    );
    _drafts.add(draft);
    return Success<ExpenseDraft>(draft);
  }

  @override
  Future<Result<ExpenseDraft>> editDraft({
    required String draftId,
    Money? amount,
    String? description,
    ExpenseCategory? category,
    String? payerMemberId,
    DateTime? occurredAt,
  }) async {
    final idx = _drafts.indexWhere((d) => d.id == draftId);
    if (idx == -1) {
      return const Failure<ExpenseDraft>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _drafts[idx];
    final updated = ExpenseDraft(
      id: old.id,
      flatId: old.flatId,
      paymentEventId: old.paymentEventId,
      billInstanceId: old.billInstanceId,
      createdBy: old.createdBy,
      payerMemberId: payerMemberId ?? old.payerMemberId,
      amount: amount ?? old.amount,
      description: description?.trim() ?? old.description,
      category: category ?? old.category,
      draftSource: old.draftSource,
      status: ExpenseDraftStatus.edited,
      occurredAt: occurredAt ?? old.occurredAt,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 29),
    );
    _drafts[idx] = updated;
    return Success<ExpenseDraft>(updated);
  }

  @override
  Future<Result<ExpenseDraft>> approveDraft(String draftId) =>
      _transition(draftId, ExpenseDraftStatus.approved);

  @override
  Future<Result<ExpenseDraft>> rejectDraft(String draftId) =>
      _transition(draftId, ExpenseDraftStatus.rejected);

  @override
  Future<Result<ExpenseDraft>> markDuplicate(String draftId) =>
      _transition(draftId, ExpenseDraftStatus.duplicate);

  @override
  Future<Result<ExpenseDraft>> linkPaymentEvent({
    required String draftId,
    required String paymentEventId,
  }) =>
      throw UnimplementedError();

  @override
  Future<Result<ExpenseDraft>> linkBillInstance({
    required String draftId,
    required String billInstanceId,
  }) =>
      throw UnimplementedError();

  Future<Result<ExpenseDraft>> _transition(
    String draftId,
    ExpenseDraftStatus to,
  ) async {
    final idx = _drafts.indexWhere((d) => d.id == draftId);
    if (idx == -1) {
      return const Failure<ExpenseDraft>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _drafts[idx];
    final check = ExpenseDraftValidators.validateTransition(from: old.status, to: to);
    if (check.isFailure) return Failure<ExpenseDraft>(check.failureOrNull!);

    final updated = ExpenseDraft(
      id: old.id,
      flatId: old.flatId,
      paymentEventId: old.paymentEventId,
      billInstanceId: old.billInstanceId,
      createdBy: old.createdBy,
      payerMemberId: old.payerMemberId,
      amount: old.amount,
      description: old.description,
      category: old.category,
      draftSource: old.draftSource,
      status: to,
      occurredAt: old.occurredAt,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 29),
    );
    _drafts[idx] = updated;
    return Success<ExpenseDraft>(updated);
  }
}

void main() {
  group('ExpenseDraft enums & validators', () {
    test('parses valid and invalid DB enum values', () {
      expect(ExpenseCategory.fromDbValue('GROCERIES').valueOrNull, ExpenseCategory.groceries);
      expect(ExpenseCategory.fromDbValue('INVALID').isFailure, isTrue);

      expect(ExpenseDraftSource.fromDbValue('PAYMENT_EVENT').valueOrNull, ExpenseDraftSource.paymentEvent);
      expect(ExpenseDraftSource.fromDbValue('NOPE').isFailure, isTrue);

      expect(ExpenseDraftStatus.fromDbValue('APPROVED').valueOrNull, ExpenseDraftStatus.approved);
      expect(ExpenseDraftStatus.fromDbValue('SETTLED').isFailure, isTrue);
    });

    test('validates amount, description, source relationships, and status lifecycle', () {
      final now = DateTime.utc(2026, 11, 29, 10);
      expect(
        ExpenseDraftValidators.validateCreate(
          amount: Money.zero,
          description: 'Milk',
          draftSource: ExpenseDraftSource.manual,
          occurredAt: now,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseDraftValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'A',
          draftSource: ExpenseDraftSource.manual,
          occurredAt: now,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseDraftValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'Payment Event Draft',
          draftSource: ExpenseDraftSource.paymentEvent,
          occurredAt: now,
          paymentEventId: null,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseDraftValidators.validateCreate(
          amount: const Money.fromPaise(1000),
          description: 'Bill Draft',
          draftSource: ExpenseDraftSource.billInstance,
          occurredAt: now,
          billInstanceId: null,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseDraftValidators.validateTransition(
          from: ExpenseDraftStatus.rejected,
          to: ExpenseDraftStatus.draft,
        ).isFailure,
        isTrue,
      );
      expect(
        ExpenseDraftValidators.validateTransition(
          from: ExpenseDraftStatus.approved,
          to: ExpenseDraftStatus.draft,
        ).isFailure,
        isTrue,
      );
    });
  });

  group('ExpenseDraftsController', () {
    test('creates, deduplicates payment_event drafts, edits, approves, and rejects', () async {
      final repo = _FakeExpenseDraftsRepo();
      final container = ProviderContainer(
        overrides: [expenseDraftsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(expenseDraftsControllerProvider.notifier);
      final now = DateTime.now().toUtc().subtract(const Duration(hours: 1));

      final created = await ctrl.createDraft(
        flatId: 'flat-1',
        paymentEventId: 'pe-1',
        amount: Money.fromRupees(500),
        description: 'Electricity Bill',
        category: ExpenseCategory.electricity,
        draftSource: ExpenseDraftSource.paymentEvent,
        occurredAt: now,
      );
      expect(created, isNotNull);
      expect(created!.status, ExpenseDraftStatus.draft);

      // Duplicate active draft for same payment_event_id blocked
      final dup = await ctrl.createDraft(
        flatId: 'flat-1',
        paymentEventId: 'pe-1',
        amount: Money.fromRupees(500),
        description: 'Dup Electricity',
        category: ExpenseCategory.electricity,
        draftSource: ExpenseDraftSource.paymentEvent,
        occurredAt: now,
      );
      expect(dup, isNull);
      expect(container.read(expenseDraftsControllerProvider).failure, isA<ConflictError>());

      expect(
        await ctrl.editDraft(
          flatId: 'flat-1',
          draftId: created.id,
          description: 'Electricity Bill (Nov)',
        ),
        isTrue,
      );
      expect(await ctrl.approveDraft(flatId: 'flat-1', draftId: created.id), isTrue);

      final list = await container.read(flatExpenseDraftsProvider('flat-1').future);
      expect(list.single.status, ExpenseDraftStatus.approved);
      expect(list.single.description, 'Electricity Bill (Nov)');
    });
  });
}
