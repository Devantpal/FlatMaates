import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'expense_draft_models.dart';

/// Repository contract for managing pre-approval expense drafts (Phase 3.4).
abstract interface class ExpenseDraftsRepository {
  Future<Result<List<ExpenseDraft>>> getFlatDrafts(String flatId);

  Future<Result<ExpenseDraft>> getDraftById(String draftId);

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
  });

  Future<Result<ExpenseDraft>> editDraft({
    required String draftId,
    Money? amount,
    String? description,
    ExpenseCategory? category,
    String? payerMemberId,
    DateTime? occurredAt,
  });

  Future<Result<ExpenseDraft>> approveDraft(String draftId);

  Future<Result<ExpenseDraft>> rejectDraft(String draftId);

  Future<Result<ExpenseDraft>> markDuplicate(String draftId);

  Future<Result<ExpenseDraft>> linkPaymentEvent({
    required String draftId,
    required String paymentEventId,
  });

  Future<Result<ExpenseDraft>> linkBillInstance({
    required String draftId,
    required String billInstanceId,
  });
}
