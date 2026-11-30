import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/supabase_flat_repository.dart';
import '../domain/flat_models.dart';
import '../domain/flat_repository.dart';

final flatRepositoryProvider = Provider<FlatRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseFlatRepository(client, db);
});

final myFlatsProvider = FutureProvider<List<Flat>>((ref) async {
  final result = await ref.watch(flatRepositoryProvider).getMyFlats();
  return result.fold(
    onSuccess: (flats) => flats,
    onFailure: (failure) => throw failure,
  );
});

final flatDetailProvider =
    FutureProvider.family<Flat, String>((ref, flatId) async {
  final result = await ref.watch(flatRepositoryProvider).getFlatById(flatId);
  return result.fold(
    onSuccess: (flat) => flat,
    onFailure: (failure) => throw failure,
  );
});

final flatInvitesProvider =
    FutureProvider.family<List<FlatInvite>, String>((ref, flatId) async {
  final result = await ref.watch(flatRepositoryProvider).getFlatInvites(flatId);
  return result.fold(
    onSuccess: (invites) => invites,
    onFailure: (failure) => throw failure,
  );
});

final class FlatActionState {
  const FlatActionState({
    this.isLoading = false,
    this.failure,
    this.lastCreatedInvite,
  });

  final bool isLoading;
  final AppFailure? failure;
  final CreatedInviteResult? lastCreatedInvite;

  FlatActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    CreatedInviteResult? lastCreatedInvite,
    bool clearFailure = false,
    bool clearInvite = false,
  }) {
    return FlatActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
      lastCreatedInvite:
          clearInvite ? null : (lastCreatedInvite ?? this.lastCreatedInvite),
    );
  }
}

class FlatController extends Notifier<FlatActionState> {
  @override
  FlatActionState build() => const FlatActionState();

  Future<Flat?> createFlat({
    required String name,
    String? description,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(flatRepositoryProvider).createFlat(
          name: name,
          description: description,
        );
    return res.fold(
      onSuccess: (flat) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(myFlatsProvider);
        return flat;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<CreatedInviteResult?> createInvite({
    required String flatId,
    int expiresInHours = 72,
    int maxUses = 10,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(flatRepositoryProvider).createInvite(
          flatId: flatId,
          expiresInHours: expiresInHours,
          maxUses: maxUses,
        );
    return res.fold(
      onSuccess: (invite) {
        state = state.copyWith(
          isLoading: false,
          clearFailure: true,
          lastCreatedInvite: invite,
        );
        ref.invalidate(flatInvitesProvider(flatId));
        return invite;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return null;
      },
    );
  }

  Future<bool> revokeInvite({
    required String flatId,
    required String inviteId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(flatRepositoryProvider).revokeInvite(inviteId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatInvitesProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<JoinFlatResult?> joinFlatWithInvite(String rawCode) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(flatRepositoryProvider).joinFlatWithInvite(rawCode);
    return res.fold(
      onSuccess: (joined) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(myFlatsProvider);
        return joined;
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

final flatControllerProvider =
    NotifierProvider<FlatController, FlatActionState>(FlatController.new);
