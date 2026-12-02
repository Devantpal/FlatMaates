import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../flat/presentation/flat_providers.dart';
import '../data/supabase_members_repository.dart';
import '../domain/members_repository.dart';
import '../domain/membership_models.dart';

final membersRepositoryProvider = Provider<MembersRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return SupabaseMembersRepository(client, db);
});

final flatMembersProvider =
    FutureProvider.family<List<FlatMember>, String>((ref, flatId) async {
  final res = await ref.watch(membersRepositoryProvider).getFlatMembers(flatId);
  return res.fold(
    onSuccess: (members) => members,
    onFailure: (failure) => throw failure,
  );
});

final class MembersActionState {
  const MembersActionState({this.isLoading = false, this.failure});

  final bool isLoading;
  final AppFailure? failure;

  MembersActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return MembersActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

class MembersController extends Notifier<MembersActionState> {
  @override
  MembersActionState build() => const MembersActionState();

  Future<bool> changeRole({
    required String flatId,
    required String memberId,
    required FlatRole newRole,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(membersRepositoryProvider).changeMemberRole(
          memberId: memberId,
          newRole: newRole,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatMembersProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> transferOwnership({
    required String flatId,
    required String targetMemberId,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(membersRepositoryProvider).transferOwnership(
          flatId: flatId,
          targetMemberId: targetMemberId,
        );
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatMembersProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> removeMember({
    required String flatId,
    required String memberId,
    String? reason,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref
        .read(membersRepositoryProvider)
        .removeMember(memberId, reason: reason);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(flatMembersProvider(flatId));
        ref.invalidate(flatDetailProvider(flatId));
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> leaveFlat(String flatId) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final res = await ref.read(membersRepositoryProvider).leaveFlat(flatId);
    return res.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        ref.invalidate(myFlatsProvider);
        ref.invalidate(flatMembersProvider(flatId));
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

final membersControllerProvider =
    NotifierProvider<MembersController, MembersActionState>(
  MembersController.new,
);
