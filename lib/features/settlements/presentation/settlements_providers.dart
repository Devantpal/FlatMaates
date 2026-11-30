import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../../payments/domain/payment_event_models.dart';
import '../data/settlements_repository.dart';
import '../data/supabase_settlements_repository.dart';
import '../domain/settlement_models.dart';
import 'member_outstanding_balances_providers.dart';

final settlementsRepositoryProvider = Provider<SettlementsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseSettlementsRepository(client, db);
});

final flatSettlementsProvider =
    FutureProvider.family<List<Settlement>, String>((ref, flatId) async {
  final res =
      await ref.watch(settlementsRepositoryProvider).getFlatSettlements(flatId);
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (failure) => throw failure,
  );
});

final class SettlementsActionState {
  const SettlementsActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  SettlementsActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return SettlementsActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class SettlementsController extends Notifier<SettlementsActionState> {
  @override
  SettlementsActionState build() => const SettlementsActionState();

  Future<Settlement?> createSettlement({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required Money amount,
    PaymentMethod paymentMethod = PaymentMethod.upi,
    String? reference,
    String? note,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(settlementsRepositoryProvider).createSettlement(
          flatId: flatId,
          fromMemberId: fromMemberId,
          toMemberId: toMemberId,
          amount: amount,
          paymentMethod: paymentMethod,
          reference: reference,
          note: note,
        );
    return res.fold(
      onSuccess: (created) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatSettlementsProvider(flatId));
        ref.invalidate(outstandingBalancesForFlatProvider(flatId));
        return created;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> completeSettlement({
    required String flatId,
    required String settlementId,
    PaymentMethod? paymentMethod,
    String? reference,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(settlementsRepositoryProvider).completeSettlement(
          settlementId: settlementId,
          paymentMethod: paymentMethod,
          reference: reference,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatSettlementsProvider(flatId));
        ref.invalidate(outstandingBalancesForFlatProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> cancelSettlement({
    required String flatId,
    required String settlementId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res =
        await ref.read(settlementsRepositoryProvider).cancelSettlement(settlementId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatSettlementsProvider(flatId));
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

final settlementsControllerProvider =
    NotifierProvider<SettlementsController, SettlementsActionState>(
  SettlementsController.new,
);
