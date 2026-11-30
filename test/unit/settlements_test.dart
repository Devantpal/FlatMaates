import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/payments/domain/payment_event_models.dart';
import 'package:flatmaates/features/settlements/data/settlements_repository.dart';
import 'package:flatmaates/features/settlements/domain/settlement_models.dart';
import 'package:flatmaates/features/settlements/presentation/settlements_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSettlementsRepo implements SettlementsRepository {
  final List<Settlement> _items = [];

  @override
  Future<Result<List<Settlement>>> getFlatSettlements(String flatId) async =>
      Success<List<Settlement>>(
        _items.where((s) => s.flatId == flatId).toList(),
      );

  @override
  Future<Result<Settlement>> createSettlement({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? reference,
    String? note,
  }) async {
    final check = SettlementValidators.validateCreate(
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: amount,
      reference: reference,
      note: note,
    );
    if (check.isFailure) return Failure<Settlement>(check.failureOrNull!);

    final now = DateTime.now().toUtc();
    final created = Settlement(
      id: 'st-${_items.length + 1}',
      flatId: flatId,
      fromMemberId: fromMemberId,
      toMemberId: toMemberId,
      amount: amount,
      status: SettlementStatus.pending,
      paymentMethod: paymentMethod,
      reference: reference,
      note: note,
      initiatedAt: now,
      createdBy: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    _items.add(created);
    return Success<Settlement>(created);
  }

  @override
  Future<Result<Settlement>> completeSettlement({
    required String settlementId,
    PaymentMethod? paymentMethod,
    String? reference,
  }) async {
    final idx = _items.indexWhere((s) => s.id == settlementId);
    if (idx == -1) {
      return const Failure<Settlement>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _items[idx];
    if (old.status != SettlementStatus.pending) {
      return const Failure<Settlement>(
        BusinessRuleError(
          userMessage: 'Only PENDING settlements can be completed.',
          developerMessage: 'Invalid lifecycle transition',
        ),
      );
    }
    final now = DateTime.now().toUtc();
    final updated = Settlement(
      id: old.id,
      flatId: old.flatId,
      fromMemberId: old.fromMemberId,
      toMemberId: old.toMemberId,
      amount: old.amount,
      status: SettlementStatus.completed,
      paymentMethod: paymentMethod ?? old.paymentMethod,
      reference: reference ?? old.reference,
      note: old.note,
      initiatedAt: old.initiatedAt,
      confirmedAt: now,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: now,
    );
    _items[idx] = updated;
    return Success<Settlement>(updated);
  }

  @override
  Future<Result<Settlement>> cancelSettlement(String settlementId) async {
    final idx = _items.indexWhere((s) => s.id == settlementId);
    if (idx == -1) {
      return const Failure<Settlement>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _items[idx];
    if (old.status != SettlementStatus.pending) {
      return const Failure<Settlement>(
        BusinessRuleError(
          userMessage: 'Only PENDING settlements can be cancelled.',
          developerMessage: 'Invalid lifecycle transition',
        ),
      );
    }
    final updated = Settlement(
      id: old.id,
      flatId: old.flatId,
      fromMemberId: old.fromMemberId,
      toMemberId: old.toMemberId,
      amount: old.amount,
      status: SettlementStatus.cancelled,
      paymentMethod: old.paymentMethod,
      reference: old.reference,
      note: old.note,
      initiatedAt: old.initiatedAt,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    _items[idx] = updated;
    return Success<Settlement>(updated);
  }
}

void main() {
  group('SettlementStatus & SettlementValidators', () {
    test('parses valid and invalid DB statuses', () {
      expect(SettlementStatus.fromDbValue('PENDING').valueOrNull, SettlementStatus.pending);
      expect(SettlementStatus.fromDbValue('COMPLETED').valueOrNull, SettlementStatus.completed);
      expect(SettlementStatus.fromDbValue('CANCELLED').valueOrNull, SettlementStatus.cancelled);
      expect(SettlementStatus.fromDbValue('FAILED').isFailure, isTrue);
    });

    test('rejects self-settlement and non-positive amounts', () {
      expect(
        SettlementValidators.validateCreate(
          fromMemberId: 'm1',
          toMemberId: 'm1',
          amount: const Money.fromPaise(1000),
        ).isFailure,
        isTrue,
      );
      expect(
        SettlementValidators.validateCreate(
          fromMemberId: 'm1',
          toMemberId: 'm2',
          amount: Money.zero,
        ).isFailure,
        isTrue,
      );
      expect(
        SettlementValidators.validateCreate(
          fromMemberId: 'm1',
          toMemberId: 'm2',
          amount: const Money.fromPaise(40000),
        ).isSuccess,
        isTrue,
      );
    });
  });

  group('SettlementsController', () {
    test('creates, completes, cancels, and blocks invalid lifecycle transitions', () async {
      final repo = _FakeSettlementsRepo();
      final container = ProviderContainer(
        overrides: [settlementsRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(settlementsControllerProvider.notifier);

      final s1 = await ctrl.createSettlement(
        flatId: 'flat-1',
        fromMemberId: 'm-a',
        toMemberId: 'm-devant',
        amount: Money.fromRupees(400),
      );
      expect(s1, isNotNull);
      expect(s1!.status, SettlementStatus.pending);

      expect(
        await ctrl.completeSettlement(
          flatId: 'flat-1',
          settlementId: s1.id,
          reference: 'UTR-123',
        ),
        isTrue,
      );

      // Cannot cancel a completed settlement
      expect(
        await ctrl.cancelSettlement(flatId: 'flat-1', settlementId: s1.id),
        isFalse,
      );
      expect(container.read(settlementsControllerProvider).failure, isA<BusinessRuleError>());

      final list = await container.read(flatSettlementsProvider('flat-1').future);
      expect(list.single.status, SettlementStatus.completed);
      expect(list.single.confirmedAt, isNotNull);
    });
  });
}
