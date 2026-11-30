import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../data/supabase_expense_splits_repository.dart';
import '../domain/expense_split_models.dart';
import '../domain/expense_splits_repository.dart';

final expenseSplitsRepositoryProvider = Provider<ExpenseSplitsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseExpenseSplitsRepository(client, db);
});

final expenseSplitsProvider =
    FutureProvider.family<List<ExpenseSplit>, String>((ref, expenseId) async {
  final res =
      await ref.watch(expenseSplitsRepositoryProvider).getSplitsForExpense(expenseId);
  return res.fold(
    onSuccess: (splits) => splits,
    onFailure: (failure) => throw failure,
  );
});

final class ExpenseSplitsActionState {
  const ExpenseSplitsActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  ExpenseSplitsActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ExpenseSplitsActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class ExpenseSplitsController extends Notifier<ExpenseSplitsActionState> {
  @override
  ExpenseSplitsActionState build() => const ExpenseSplitsActionState();

  Future<List<ExpenseSplit>?> createSplits({
    required String expenseId,
    required Money expectedExpenseAmount,
    required List<ExpenseSplitAllocation> allocations,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseSplitsRepositoryProvider).createExpenseSplits(
          expenseId: expenseId,
          expectedExpenseAmount: expectedExpenseAmount,
          allocations: allocations,
        );
    return res.fold(
      onSuccess: (splits) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(expenseSplitsProvider(expenseId));
        return splits;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final expenseSplitsControllerProvider =
    NotifierProvider<ExpenseSplitsController, ExpenseSplitsActionState>(
  ExpenseSplitsController.new,
);
