import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'expense_draft_models.dart';
import 'expense_models.dart';

/// Repository contract for authoritative Official Expenses (Phase 3.5).
abstract interface class ExpensesRepository {
  Future<Result<List<Expense>>> getFlatExpenses(String flatId);

  Future<Result<Expense>> createOfficialExpenseFromApprovedDraft({
    required String draftId,
    String? payerMemberId,
  });

  Future<Result<Expense>> createOfficialExpense({
    required String flatId,
    String? paymentEventId,
    String? billInstanceId,
    String? payerMemberId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required DateTime occurredAt,
  });
}
