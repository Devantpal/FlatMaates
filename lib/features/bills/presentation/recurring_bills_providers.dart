import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../data/supabase_recurring_bills_repository.dart';
import '../domain/recurring_bill_models.dart';
import '../domain/recurring_bills_repository.dart';

final recurringBillsRepositoryProvider = Provider<RecurringBillsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseRecurringBillsRepository(client, db);
});

final flatRecurringBillsProvider =
    FutureProvider.family<List<RecurringBill>, String>((ref, flatId) async {
  final res = await ref.watch(recurringBillsRepositoryProvider).getFlatBills(flatId);
  return res.fold(
    onSuccess: (bills) => bills,
    onFailure: (failure) => throw failure,
  );
});

final class RecurringBillsActionState {
  const RecurringBillsActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  RecurringBillsActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return RecurringBillsActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class RecurringBillsController extends Notifier<RecurringBillsActionState> {
  @override
  RecurringBillsActionState build() => const RecurringBillsActionState();

  Future<RecurringBill?> createBill({
    required String flatId,
    required String name,
    required BillCategory category,
    required Money expectedAmount,
    BillFrequency frequency = BillFrequency.monthly,
    required int dueDay,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(recurringBillsRepositoryProvider).createBill(
          flatId: flatId,
          name: name,
          category: category,
          expectedAmount: expectedAmount,
          frequency: frequency,
          dueDay: dueDay,
        );
    return res.fold(
      onSuccess: (bill) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatRecurringBillsProvider(flatId));
        return bill;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> updateBill({
    required String flatId,
    required String billId,
    String? name,
    BillCategory? category,
    Money? expectedAmount,
    BillFrequency? frequency,
    int? dueDay,
    bool? active,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(recurringBillsRepositoryProvider).updateBill(
          billId: billId,
          name: name,
          category: category,
          expectedAmount: expectedAmount,
          frequency: frequency,
          dueDay: dueDay,
          active: active,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatRecurringBillsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> setBillActive({
    required String flatId,
    required String billId,
    required bool active,
  }) {
    return updateBill(flatId: flatId, billId: billId, active: active);
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final recurringBillsControllerProvider =
    NotifierProvider<RecurringBillsController, RecurringBillsActionState>(
  RecurringBillsController.new,
);
