import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../settlements/presentation/member_outstanding_balances_providers.dart';
import '../data/supabase_expenses_repository.dart';
import '../domain/expense_draft_models.dart';
import '../domain/expense_models.dart';
import '../domain/expenses_repository.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseExpensesRepository(client, db);
});

final flatExpensesProvider =
    FutureProvider.family<List<Expense>, String>((ref, flatId) async {
  final res = await ref.watch(expensesRepositoryProvider).getFlatExpenses(flatId);
  return res.fold(
    onSuccess: (expenses) => expenses,
    onFailure: (failure) => throw failure,
  );
});

final class ExpensesActionState {
  const ExpensesActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  ExpensesActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ExpensesActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class ExpensesController extends Notifier<ExpensesActionState> {
  @override
  ExpensesActionState build() => const ExpensesActionState();

  Future<Expense?> createFromApprovedDraft({
    required String flatId,
    required String draftId,
    String? payerMemberId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref
        .read(expensesRepositoryProvider)
        .createOfficialExpenseFromApprovedDraft(
          draftId: draftId,
          payerMemberId: payerMemberId,
        );
    return res.fold(
      onSuccess: (expense) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpensesProvider(flatId));
        return expense;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<Expense?> createDirect({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required DateTime occurredAt,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expensesRepositoryProvider).createOfficialExpense(
          flatId: flatId,
          paymentEventId: paymentEventId,
          billInstanceId: billInstanceId,
          payerMemberId: payerMemberId,
          amount: amount,
          description: description,
          category: category,
          occurredAt: occurredAt,
        );
    return res.fold(
      onSuccess: (expense) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpensesProvider(flatId));
        return expense;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> cancelExpense({
    required String flatId,
    required String expenseId,
    String? reason,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expensesRepositoryProvider).cancelExpense(
          expenseId: expenseId,
          reason: reason,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpensesProvider(flatId));
        ref.invalidate(flatDashboardProvider(flatId));
        ref.invalidate(outstandingBalancesForFlatProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final expensesControllerProvider =
    NotifierProvider<ExpensesController, ExpensesActionState>(
  ExpensesController.new,
);
