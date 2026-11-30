import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/money.dart';
import '../data/supabase_bill_instances_repository.dart';
import '../domain/bill_instance_models.dart';
import '../domain/bill_instances_repository.dart';

final billInstancesRepositoryProvider = Provider<BillInstancesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseBillInstancesRepository(client, db);
});

final flatBillInstancesProvider =
    FutureProvider.family<List<BillInstance>, String>((ref, flatId) async {
  final res =
      await ref.watch(billInstancesRepositoryProvider).getFlatBillInstances(flatId);
  return res.fold(
    onSuccess: (instances) => instances,
    onFailure: (failure) => throw failure,
  );
});

final class BillInstancesActionState {
  const BillInstancesActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  BillInstancesActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return BillInstancesActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class BillInstancesController extends Notifier<BillInstancesActionState> {
  @override
  BillInstancesActionState build() => const BillInstancesActionState();

  Future<BillInstance?> createInstance({
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required Money expectedAmount,
    required DateTime dueDate,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(billInstancesRepositoryProvider).createBillInstance(
          flatId: flatId,
          recurringBillId: recurringBillId,
          billingMonth: billingMonth,
          expectedAmount: expectedAmount,
          dueDate: dueDate,
        );
    return res.fold(
      onSuccess: (instance) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatBillInstancesProvider(flatId));
        return instance;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> markPaid({
    required String flatId,
    required String instanceId,
    required Money actualAmount,
    DateTime? paidAt,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(billInstancesRepositoryProvider).markPaid(
          instanceId: instanceId,
          actualAmount: actualAmount,
          paidAt: paidAt,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatBillInstancesProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> updateStatus({
    required String flatId,
    required String instanceId,
    required BillInstanceStatus status,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(billInstancesRepositoryProvider).updateStatus(
          instanceId: instanceId,
          status: status,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatBillInstancesProvider(flatId));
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

final billInstancesControllerProvider =
    NotifierProvider<BillInstancesController, BillInstancesActionState>(
  BillInstancesController.new,
);
