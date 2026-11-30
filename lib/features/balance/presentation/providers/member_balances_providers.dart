import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/bootstrap/providers.dart';
import '../../data/member_balances_repository.dart';
import '../../data/supabase_member_balances_repository.dart';
import '../../domain/member_balance.dart';

final memberBalancesRepositoryProvider =
    Provider<MemberBalancesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseMemberBalancesRepository(client, db);
});

final balancesForFlatProvider =
    FutureProvider.family<List<MemberBalance>, String>((ref, flatId) async {
  final res = await ref
      .watch(memberBalancesRepositoryProvider)
      .getBalancesForFlat(flatId);
  return res.fold(
    onSuccess: (balances) => balances,
    onFailure: (failure) => throw failure,
  );
});

final memberBalanceProvider =
    FutureProvider.family<MemberBalance?, ({String flatId, String memberId})>(
  (ref, args) async {
    final res = await ref
        .watch(memberBalancesRepositoryProvider)
        .getBalanceForMember(flatId: args.flatId, memberId: args.memberId);
    return res.fold(
      onSuccess: (balance) => balance,
      onFailure: (failure) => throw failure,
    );
  },
);
