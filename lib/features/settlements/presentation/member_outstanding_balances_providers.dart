import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../application/debt_simplification_service.dart';
import '../data/member_outstanding_balances_repository.dart';
import '../data/supabase_member_outstanding_balances_repository.dart';
import '../domain/member_outstanding_balance_models.dart';
import '../domain/settlement_suggestion.dart';

final memberOutstandingBalancesRepositoryProvider =
    Provider<MemberOutstandingBalancesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseMemberOutstandingBalancesRepository(client, db);
});

final outstandingBalancesForFlatProvider =
    FutureProvider.family<List<MemberOutstandingBalance>, String>(
  (ref, flatId) async {
    final res = await ref
        .watch(memberOutstandingBalancesRepositoryProvider)
        .getOutstandingBalancesForFlat(flatId);
    return res.fold(
      onSuccess: (items) => items,
      onFailure: (failure) => throw failure,
    );
  },
);

final memberOutstandingBalanceProvider = FutureProvider.family<
    MemberOutstandingBalance?, ({String flatId, String memberId})>(
  (ref, args) async {
    final res = await ref
        .watch(memberOutstandingBalancesRepositoryProvider)
        .getOutstandingBalanceForMember(
          flatId: args.flatId,
          memberId: args.memberId,
        );
    return res.fold(
      onSuccess: (item) => item,
      onFailure: (failure) => throw failure,
    );
  },
);

final debtSimplificationServiceProvider = Provider<DebtSimplificationService>(
  (ref) => const DebtSimplificationService(),
);

final settlementSuggestionsProvider =
    Provider.family<AsyncValue<List<SettlementSuggestion>>, String>(
  (ref, flatId) {
    final balancesAsync = ref.watch(outstandingBalancesForFlatProvider(flatId));
    final service = ref.watch(debtSimplificationServiceProvider);
    return balancesAsync.whenData(service.simplify);
  },
);
