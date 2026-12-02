import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/bills/domain/bill_instance_models.dart';
import 'package:flatmaates/features/bills/domain/bill_instances_repository.dart';
import 'package:flatmaates/features/bills/presentation/bill_instances_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBillInstancesRepo implements BillInstancesRepository {
  final List<BillInstance> _items = [];

  @override
  Future<Result<List<BillInstance>>> getFlatBillInstances(
    String flatId, {
    DateTime? billingMonth,
  }) async =>
      Success<List<BillInstance>>(
        _items.where((i) => i.flatId == flatId).toList(),
      );

  @override
  Future<Result<void>> markPaidWithExpense({
    required String instanceId,
    required Money actualAmount,
    String? payerMemberId,
    DateTime? paidAt,
  }) async =>
      const Success<void>(null);

  @override
  Future<Result<BillInstance>> createBillInstance({
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required Money expectedAmount,
    required DateTime dueDate,
  }) async {
    final norm = BillInstanceValidators.normalizeBillingMonth(billingMonth);
    final dup = _items.any(
      (i) => i.recurringBillId == recurringBillId && i.billingMonth == norm,
    );
    if (dup) {
      return const Failure<BillInstance>(
        ConflictError(developerMessage: 'Duplicate billing month'),
      );
    }
    final now = DateTime.utc(2026, 11, 28);
    final inst = BillInstance(
      id: 'inst-${_items.length + 1}',
      flatId: flatId,
      recurringBillId: recurringBillId,
      billingMonth: norm,
      expectedAmount: expectedAmount,
      dueDate: dueDate,
      status: BillInstanceStatus.pending,
      createdBy: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    _items.add(inst);
    return Success<BillInstance>(inst);
  }

  @override
  Future<Result<BillInstance>> markPaid({
    required String instanceId,
    required Money actualAmount,
    DateTime? paidAt,
  }) async {
    final idx = _items.indexWhere((i) => i.id == instanceId);
    if (idx == -1) {
      return const Failure<BillInstance>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _items[idx];
    final updated = BillInstance(
      id: old.id,
      flatId: old.flatId,
      recurringBillId: old.recurringBillId,
      billingMonth: old.billingMonth,
      expectedAmount: old.expectedAmount,
      actualAmount: actualAmount,
      dueDate: old.dueDate,
      status: BillInstanceStatus.paid,
      paidAt: paidAt ?? DateTime.utc(2026, 11, 28),
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 28),
    );
    _items[idx] = updated;
    return Success<BillInstance>(updated);
  }

  @override
  Future<Result<BillInstance>> updateStatus({
    required String instanceId,
    required BillInstanceStatus status,
  }) async {
    final idx = _items.indexWhere((i) => i.id == instanceId);
    if (idx == -1) {
      return const Failure<BillInstance>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _items[idx];
    final updated = BillInstance(
      id: old.id,
      flatId: old.flatId,
      recurringBillId: old.recurringBillId,
      billingMonth: old.billingMonth,
      expectedAmount: old.expectedAmount,
      actualAmount: old.actualAmount,
      dueDate: old.dueDate,
      status: status,
      paidAt: null,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 28),
    );
    _items[idx] = updated;
    return Success<BillInstance>(updated);
  }
}

void main() {
  group('BillInstanceStatus & BillInstanceValidators', () {
    test('parses valid and invalid DB status values', () {
      expect(BillInstanceStatus.fromDbValue('PENDING').valueOrNull, BillInstanceStatus.pending);
      expect(BillInstanceStatus.fromDbValue('PAID').valueOrNull, BillInstanceStatus.paid);
      expect(BillInstanceStatus.fromDbValue('OVERDUE').valueOrNull, BillInstanceStatus.overdue);
      expect(BillInstanceStatus.fromDbValue('WAIVED').valueOrNull, BillInstanceStatus.waived);
      expect(BillInstanceStatus.fromDbValue('UNKNOWN').isFailure, isTrue);
    });

    test('normalizes billing month and validates amounts & paidAt consistency', () {
      final norm = BillInstanceValidators.normalizeBillingMonth(DateTime(2026, 11, 18));
      expect(norm, DateTime.utc(2026, 11, 1));

      expect(
        BillInstanceValidators.validateCreate(
          billingMonth: DateTime.utc(2026, 11, 15),
          expectedAmount: const Money.fromPaise(1000),
          status: BillInstanceStatus.pending,
        ).isFailure,
        isTrue,
      );

      expect(
        BillInstanceValidators.validateCreate(
          billingMonth: norm,
          expectedAmount: Money.zero,
          status: BillInstanceStatus.pending,
        ).isFailure,
        isTrue,
      );

      expect(
        BillInstanceValidators.validateCreate(
          billingMonth: norm,
          expectedAmount: const Money.fromPaise(1000),
          status: BillInstanceStatus.paid,
          paidAt: null,
        ).isFailure,
        isTrue,
      );

      expect(
        BillInstanceValidators.validateCreate(
          billingMonth: norm,
          expectedAmount: const Money.fromPaise(1000),
          status: BillInstanceStatus.pending,
          paidAt: DateTime.utc(2026, 11, 5),
        ).isFailure,
        isTrue,
      );

      expect(
        BillInstanceValidators.validateCreate(
          billingMonth: norm,
          expectedAmount: const Money.fromPaise(2500000),
          status: BillInstanceStatus.pending,
        ).isSuccess,
        isTrue,
      );
    });
  });

  group('BillInstancesController', () {
    test('creates instance, prevents duplicate month, and marks paid', () async {
      final repo = _FakeBillInstancesRepo();
      final container = ProviderContainer(
        overrides: [
          billInstancesRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(billInstancesControllerProvider.notifier);
      final created = await ctrl.createInstance(
        flatId: 'flat-1',
        recurringBillId: 'bill-1',
        billingMonth: DateTime.utc(2026, 11, 1),
        expectedAmount: Money.fromRupees(25000),
        dueDate: DateTime.utc(2026, 11, 5),
      );
      expect(created, isNotNull);
      expect(created!.status, BillInstanceStatus.pending);

      final dup = await ctrl.createInstance(
        flatId: 'flat-1',
        recurringBillId: 'bill-1',
        billingMonth: DateTime.utc(2026, 11, 20),
        expectedAmount: Money.fromRupees(25000),
        dueDate: DateTime.utc(2026, 11, 5),
      );
      expect(dup, isNull);
      expect(container.read(billInstancesControllerProvider).failure, isA<ConflictError>());

      final paid = await ctrl.markPaid(
        flatId: 'flat-1',
        instanceId: created.id,
        actualAmount: Money.fromRupees(25000),
      );
      expect(paid, isTrue);

      final list = await container.read(flatBillInstancesProvider('flat-1').future);
      expect(list.single.status, BillInstanceStatus.paid);
      expect(list.single.actualAmount?.paise, 2500000);
    });
  });
}
