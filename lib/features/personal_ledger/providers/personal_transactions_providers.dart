import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/personal_transactions_repository.dart';
import '../data/supabase_personal_transactions_repository.dart';
import '../domain/personal_balance.dart';
import '../domain/personal_transaction.dart';

final personalTransactionsRepositoryProvider =
    Provider<PersonalTransactionsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabasePersonalTransactionsRepository(client, db);
});

final flatPersonalTransactionsProvider =
    FutureProvider.family<List<PersonalTransaction>, String>(
  (ref, flatId) async {
    final res = await ref
        .watch(personalTransactionsRepositoryProvider)
        .getTransactions(flatId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

final personalBalancesProvider =
    FutureProvider.family<List<PersonalBalance>, String>(
  (ref, flatId) async {
    final res = await ref
        .watch(personalTransactionsRepositoryProvider)
        .getPersonalBalances(flatId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

final myPersonalTransactionsProvider = Provider.family<
    AsyncValue<List<PersonalTransaction>>, ({String flatId, String memberId})>(
  (ref, args) {
    final allAsync = ref.watch(flatPersonalTransactionsProvider(args.flatId));
    return allAsync.whenData(
      (items) => items
          .where(
            (tx) =>
                tx.fromMemberId == args.memberId ||
                tx.toMemberId == args.memberId,
          )
          .toList(growable: false),
    );
  },
);

class PersonalTransactionsActionState {
  const PersonalTransactionsActionState({
    this.isSubmitting = false,
    this.failure,
  });

  final bool isSubmitting;
  final AppFailure? failure;
}

final personalTransactionsControllerProvider = NotifierProvider<
    PersonalTransactionsController, PersonalTransactionsActionState>(
  PersonalTransactionsController.new,
);

class PersonalTransactionsController
    extends Notifier<PersonalTransactionsActionState> {
  @override
  PersonalTransactionsActionState build() =>
      const PersonalTransactionsActionState();

  Future<PersonalTransaction?> createTransaction({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  }) async {
    state = const PersonalTransactionsActionState(isSubmitting: true);
    final res = await ref
        .read(personalTransactionsRepositoryProvider)
        .createTransaction(
          flatId: flatId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amountPaise: amountPaise,
          description: description,
          occurredAt: occurredAt,
        );
    return res.fold(
      onSuccess: (tx) {
        state = const PersonalTransactionsActionState();
        ref.invalidate(flatPersonalTransactionsProvider(flatId));
        ref.invalidate(personalBalancesProvider(flatId));
        return tx;
      },
      onFailure: (failure) {
        state = PersonalTransactionsActionState(failure: failure);
        return null;
      },
    );
  }

  Future<PersonalTransaction?> cancelTransaction({
    required String flatId,
    required String transactionId,
  }) async {
    state = const PersonalTransactionsActionState(isSubmitting: true);
    final res = await ref
        .read(personalTransactionsRepositoryProvider)
        .cancelTransaction(transactionId);
    return res.fold(
      onSuccess: (tx) {
        state = const PersonalTransactionsActionState();
        ref.invalidate(flatPersonalTransactionsProvider(flatId));
        ref.invalidate(personalBalancesProvider(flatId));
        return tx;
      },
      onFailure: (failure) {
        state = PersonalTransactionsActionState(failure: failure);
        return null;
      },
    );
  }
}
