import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'expense_split_models.dart';

/// Repository contract for atomic Expense Splits (Phase 3.6).
abstract interface class ExpenseSplitsRepository {
  Future<Result<List<ExpenseSplit>>> getSplitsForExpense(String expenseId);

  Future<Result<List<ExpenseSplit>>> createExpenseSplits({
    required String expenseId,
    required Money expectedExpenseAmount,
    required List<ExpenseSplitAllocation> allocations,
  });
}
