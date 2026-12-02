import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/bills/domain/recurring_bill_models.dart';
import 'package:flatmaates/features/bills/domain/recurring_bills_repository.dart';
import 'package:flatmaates/features/bills/presentation/recurring_bills_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRecurringBillsRepo implements RecurringBillsRepository {
  final List<RecurringBill> _bills = [];
  bool failNext = false;

  @override
  Future<Result<List<RecurringBill>>> getFlatBills(String flatId) async =>
      Success<List<RecurringBill>>(
        _bills.where((b) => b.flatId == flatId).toList(),
      );

  @override
  Future<Result<RecurringBill>> createBill({
    required String flatId,
    required String name,
    required BillCategory category,
    required Money expectedAmount,
    BillFrequency frequency = BillFrequency.monthly,
    required int dueDay,
    int reminderDaysBefore = 3,
  }) async {
    final check = RecurringBillValidators.validateInput(
      name: name,
      expectedAmount: expectedAmount,
      dueDay: dueDay,
    );
    if (check.isFailure) return Failure<RecurringBill>(check.failureOrNull!);
    if (failNext) {
      return const Failure<RecurringBill>(
        AuthorizationError(developerMessage: 'Fake forbidden'),
      );
    }
    final now = DateTime.utc(2026, 11, 28);
    final bill = RecurringBill(
      id: 'bill-${_bills.length + 1}',
      flatId: flatId,
      name: name.trim(),
      category: category,
      expectedAmount: expectedAmount,
      frequency: frequency,
      dueDay: dueDay,
      active: true,
      createdBy: 'u1',
      createdAt: now,
      updatedAt: now,
    );
    _bills.add(bill);
    return Success<RecurringBill>(bill);
  }

  @override
  Future<Result<RecurringBill>> updateBill({
    required String billId,
    String? name,
    BillCategory? category,
    Money? expectedAmount,
    BillFrequency? frequency,
    int? dueDay,
    int? reminderDaysBefore,
    bool? active,
  }) async {
    final idx = _bills.indexWhere((b) => b.id == billId);
    if (idx == -1) {
      return const Failure<RecurringBill>(
        DatabaseError(developerMessage: 'Not found'),
      );
    }
    final old = _bills[idx];
    final updated = RecurringBill(
      id: old.id,
      flatId: old.flatId,
      name: name ?? old.name,
      category: category ?? old.category,
      expectedAmount: expectedAmount ?? old.expectedAmount,
      frequency: frequency ?? old.frequency,
      dueDay: dueDay ?? old.dueDay,
      active: active ?? old.active,
      createdBy: old.createdBy,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 11, 28),
    );
    _bills[idx] = updated;
    return Success<RecurringBill>(updated);
  }

  @override
  Future<Result<RecurringBill>> setBillActive({
    required String billId,
    required bool active,
  }) =>
      updateBill(billId: billId, active: active);
}

void main() {
  group('BillCategory & BillFrequency', () {
    test('parses valid and invalid DB values', () {
      expect(BillCategory.fromDbValue('RENT').valueOrNull, BillCategory.rent);
      expect(BillCategory.fromDbValue('WIFI').valueOrNull, BillCategory.wifi);
      expect(BillCategory.fromDbValue('INVALID').isFailure, isTrue);

      expect(BillFrequency.fromDbValue('MONTHLY').valueOrNull, BillFrequency.monthly);
      expect(BillFrequency.fromDbValue('WEEKLY').isFailure, isTrue);
    });
  });

  group('RecurringBillValidators', () {
    test('enforces name length, positive paise, and dueDay 1..31', () {
      expect(
        RecurringBillValidators.validateInput(
          name: 'A',
          expectedAmount: const Money.fromPaise(1000),
          dueDay: 5,
        ).isFailure,
        isTrue,
      );
      expect(
        RecurringBillValidators.validateInput(
          name: 'Rent',
          expectedAmount: Money.zero,
          dueDay: 5,
        ).isFailure,
        isTrue,
      );
      expect(
        RecurringBillValidators.validateInput(
          name: 'Rent',
          expectedAmount: const Money.fromPaise(2500000),
          dueDay: 32,
        ).isFailure,
        isTrue,
      );
      expect(
        RecurringBillValidators.validateInput(
          name: 'Apartment Rent',
          expectedAmount: const Money.fromPaise(2500000),
          dueDay: 5,
        ).isSuccess,
        isTrue,
      );
    });
  });

  group('RecurringBillsController', () {
    test('creates, lists, updates, and deactivates recurring bills', () async {
      final repo = _FakeRecurringBillsRepo();
      final container = ProviderContainer(
        overrides: [
          recurringBillsRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(recurringBillsControllerProvider.notifier);
      final created = await ctrl.createBill(
        flatId: 'flat-1',
        name: 'Fiber WiFi',
        category: BillCategory.wifi,
        expectedAmount: Money.fromRupees(999),
        dueDay: 10,
      );
      expect(created, isNotNull);
      expect(created!.expectedAmount.paise, 99900);

      final deactivated = await ctrl.setBillActive(
        flatId: 'flat-1',
        billId: created.id,
        active: false,
      );
      expect(deactivated, isTrue);

      final list = await container.read(flatRecurringBillsProvider('flat-1').future);
      expect(list.length, 1);
      expect(list.first.active, isFalse);
    });
  });
}
