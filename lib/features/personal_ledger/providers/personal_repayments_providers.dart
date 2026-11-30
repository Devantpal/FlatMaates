import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/personal_repayments_repository.dart';
import '../data/supabase_personal_repayments_repository.dart';
import '../domain/personal_outstanding.dart';
import '../domain/personal_repayment.dart';
import 'personal_transactions_providers.dart';

final personalRepaymentsRepositoryProvider =
    Provider<PersonalRepaymentsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = client == null ? null : ref.watch(appDatabaseProvider);
  return SupabasePersonalRepaymentsRepository(client, db);
});

final personalRepaymentsProvider =
    FutureProvider.family<List<PersonalRepayment>, String>(
  (ref, flatId) async {
    final res = await ref
        .watch(personalRepaymentsRepositoryProvider)
        .getPersonalRepayments(flatId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

final personalOutstandingBalancesProvider =
    FutureProvider.family<List<PersonalOutstanding>, String>(
  (ref, flatId) async {
    final res = await ref
        .watch(personalRepaymentsRepositoryProvider)
        .getPersonalOutstandingBalances(flatId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

class PersonalRepaymentsActionState {
  const PersonalRepaymentsActionState({
    this.isSubmitting = false,
    this.failure,
  });

  final bool isSubmitting;
  final AppFailure? failure;
}

final personalRepaymentsControllerProvider = NotifierProvider<
    PersonalRepaymentsController, PersonalRepaymentsActionState>(
  PersonalRepaymentsController.new,
);

class PersonalRepaymentsController
    extends Notifier<PersonalRepaymentsActionState> {
  @override
  PersonalRepaymentsActionState build() =>
      const PersonalRepaymentsActionState();

  Future<PersonalRepayment?> createRepayment({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    if (state.isSubmitting) return null;
    state = const PersonalRepaymentsActionState(isSubmitting: true);
    final res = await ref
        .read(personalRepaymentsRepositoryProvider)
        .createPersonalRepayment(
          flatId: flatId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amountPaise: amountPaise,
          description: description,
          occurredAt: occurredAt,
        );
    return res.fold(
      onSuccess: (repayment) {
        state = const PersonalRepaymentsActionState();
        _invalidateDependents(flatId);
        return repayment;
      },
      onFailure: (failure) {
        state = PersonalRepaymentsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<PersonalRepayment?> cancelRepayment({
    required String flatId,
    required String repaymentId,
  }) async {
    if (state.isSubmitting) return null;
    state = const PersonalRepaymentsActionState(isSubmitting: true);
    final res = await ref
        .read(personalRepaymentsRepositoryProvider)
        .cancelPersonalRepayment(repaymentId);
    return res.fold(
      onSuccess: (repayment) {
        state = const PersonalRepaymentsActionState();
        _invalidateDependents(flatId);
        return repayment;
      },
      onFailure: (failure) {
        state = PersonalRepaymentsActionState(failure: failure);
        return null;
      },
    );
  }

  void _invalidateDependents(String flatId) {
    ref.invalidate(personalRepaymentsProvider(flatId));
    ref.invalidate(personalOutstandingBalancesProvider(flatId));
    ref.invalidate(personalBalancesProvider(flatId));
    ref.invalidate(myPersonalTransactionsProvider);
  }
}
