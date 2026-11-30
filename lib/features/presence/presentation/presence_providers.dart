import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/supabase_presence_repository.dart';
import '../domain/presence_models.dart';
import '../domain/presence_repository.dart';

final presenceRepositoryProvider = Provider<PresenceRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabasePresenceRepository(client);
});

final flatPresenceProvider =
    FutureProvider.family<List<MemberPresenceRecord>, String>((ref, flatId) async {
  final res = await ref.watch(presenceRepositoryProvider).getFlatPresence(flatId);
  return res.fold(
    onSuccess: (records) => records,
    onFailure: (failure) => throw failure,
  );
});

final class PresenceActionState {
  const PresenceActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  PresenceActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return PresenceActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class PresenceController extends Notifier<PresenceActionState> {
  @override
  PresenceActionState build() => const PresenceActionState();

  Future<bool> setPresence({
    required String flatId,
    required String flatMemberId,
    required PresenceRange range,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(presenceRepositoryProvider).setPresence(
          flatMemberId: flatMemberId,
          range: range,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatPresenceProvider(flatId));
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

final presenceControllerProvider =
    NotifierProvider<PresenceController, PresenceActionState>(
  PresenceController.new,
);
