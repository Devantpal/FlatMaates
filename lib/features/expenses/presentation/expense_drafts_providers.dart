import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../data/supabase_expense_drafts_repository.dart';
import '../domain/expense_draft_models.dart';
import '../domain/expense_drafts_repository.dart';

final expenseDraftsRepositoryProvider = Provider<ExpenseDraftsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseExpenseDraftsRepository(client, db);
});

final flatExpenseDraftsProvider =
    FutureProvider.family<List<ExpenseDraft>, String>((ref, flatId) async {
  final res =
      await ref.watch(expenseDraftsRepositoryProvider).getFlatDrafts(flatId);
  return res.fold(
    onSuccess: (drafts) => drafts,
    onFailure: (failure) => throw failure,
  );
});

final class ExpenseDraftsActionState {
  const ExpenseDraftsActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  ExpenseDraftsActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return ExpenseDraftsActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class ExpenseDraftsController extends Notifier<ExpenseDraftsActionState> {
  @override
  ExpenseDraftsActionState build() => const ExpenseDraftsActionState();

  Future<ExpenseDraft?> createDraft({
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
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseDraftsRepositoryProvider).createDraft(
          flatId: flatId,
          paymentEventId: paymentEventId,
          billInstanceId: billInstanceId,
          payerMemberId: payerMemberId,
          amount: amount,
          description: description,
          category: category,
          draftSource: draftSource,
          occurredAt: occurredAt,
          status: status,
        );
    return res.fold(
      onSuccess: (draft) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpenseDraftsProvider(flatId));
        return draft;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> editDraft({
    required String flatId,
    required String draftId,
    Money? amount,
    String? description,
    ExpenseCategory? category,
    String? payerMemberId,
    DateTime? occurredAt,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseDraftsRepositoryProvider).editDraft(
          draftId: draftId,
          amount: amount,
          description: description,
          category: category,
          payerMemberId: payerMemberId,
          occurredAt: occurredAt,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpenseDraftsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> approveDraft({
    required String flatId,
    required String draftId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseDraftsRepositoryProvider).approveDraft(draftId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpenseDraftsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> rejectDraft({
    required String flatId,
    required String draftId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseDraftsRepositoryProvider).rejectDraft(draftId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpenseDraftsProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> markDuplicate({
    required String flatId,
    required String draftId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(expenseDraftsRepositoryProvider).markDuplicate(draftId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatExpenseDraftsProvider(flatId));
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

final expenseDraftsControllerProvider =
    NotifierProvider<ExpenseDraftsController, ExpenseDraftsActionState>(
  ExpenseDraftsController.new,
);
