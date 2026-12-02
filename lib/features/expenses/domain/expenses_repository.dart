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

  /// Creates an official manual expense with automatic server-side equal split
  /// and ledger posting (bypasses approval queue).
  Future<Result<Expense>> createManualExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
  });

  /// Approves a detected notification candidate and atomically posts the
  /// official equal-split expense + approved draft provenance.
  Future<Result<Expense>> approveDetectedExpenseEqualSplit({
    required String flatId,
    required Money amount,
    required String description,
    required ExpenseCategory category,
    required String payerMemberId,
    required List<String> splitMemberIds,
    DateTime? occurredAt,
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

  Future<Result<void>> cancelExpense({
    required String expenseId,
    String? reason,
  });
}
