import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/bootstrap/providers.dart';
import '../../../../core/errors/app_failure.dart';
import '../../data/ledger_entries_repository.dart';
import '../../data/supabase_ledger_entries_repository.dart';
import '../../domain/ledger_entry.dart';

final ledgerEntriesRepositoryProvider = Provider<LedgerEntriesRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseLedgerEntriesRepository(client, db);
});

final expenseLedgerEntriesProvider =
    FutureProvider.family<List<LedgerEntry>, String>((ref, expenseId) async {
  final res = await ref
      .watch(ledgerEntriesRepositoryProvider)
      .getLedgerEntriesForExpense(expenseId);
  return res.fold(
    onSuccess: (entries) => entries,
    onFailure: (failure) => throw failure,
  );
});

final flatLedgerEntriesProvider =
    FutureProvider.family<List<LedgerEntry>, String>((ref, flatId) async {
  final res = await ref
      .watch(ledgerEntriesRepositoryProvider)
      .getLedgerEntriesForFlat(flatId);
  return res.fold(
    onSuccess: (entries) => entries,
    onFailure: (failure) => throw failure,
  );
});

final class LedgerActionState {
  const LedgerActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  LedgerActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return LedgerActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class LedgerEntriesController extends Notifier<LedgerActionState> {
  @override
  LedgerActionState build() => const LedgerActionState();

  Future<List<LedgerEntry>?> generateFromExpense({
    required String flatId,
    required String expenseId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref
        .read(ledgerEntriesRepositoryProvider)
        .createLedgerEntriesFromExpense(expenseId);
    return res.fold(
      onSuccess: (entries) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(expenseLedgerEntriesProvider(expenseId));
        ref.invalidate(flatLedgerEntriesProvider(flatId));
        return entries;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final ledgerEntriesControllerProvider =
    NotifierProvider<LedgerEntriesController, LedgerActionState>(
  LedgerEntriesController.new,
);
