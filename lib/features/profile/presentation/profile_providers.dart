import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/user_profile_repository.dart';
import '../domain/user_profile.dart';

final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseUserProfileRepository(client);
});

final userProfileProvider = FutureProvider<UserProfile?>((ref) async {
  final authUser = ref.watch(authStateStreamProvider).value ??
      ref.watch(authRepositoryProvider).getCurrentUser();
  if (authUser == null) return null;
  final res = await ref.watch(userProfileRepositoryProvider).fetchMyProfile();
  return res.fold(
    onSuccess: (profile) => profile,
    onFailure: (failure) => throw failure,
  );
});

final class ProfileActionState {
  const ProfileActionState({
    this.isSubmitting = false,
    this.notice,
    this.failure,
  });

  final bool isSubmitting;
  final String? notice;
  final AppFailure? failure;
}

final profileControllerProvider =
    NotifierProvider<ProfileController, ProfileActionState>(
  ProfileController.new,
);

class ProfileController extends Notifier<ProfileActionState> {
  @override
  ProfileActionState build() => const ProfileActionState();

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? upiId,
  }) async {
    if (state.isSubmitting) return false;
    state = const ProfileActionState(isSubmitting: true);
    final res = await ref.read(userProfileRepositoryProvider).updateMyProfile(
          fullName: fullName,
          phone: phone,
          upiId: upiId,
        );
    return res.fold(
      onSuccess: (_) {
        state = const ProfileActionState(notice: 'Profile updated.');
        ref.invalidate(userProfileProvider);
        return true;
      },
      onFailure: (failure) {
        state = ProfileActionState(failure: failure);
        return false;
      },
    );
  }

  Future<bool> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    if (state.isSubmitting) return false;
    state = const ProfileActionState(isSubmitting: true);
    final res = await ref.read(userProfileRepositoryProvider).uploadAvatar(
          bytes: bytes,
          fileExtension: fileExtension,
        );
    return res.fold(
      onSuccess: (_) {
        state = const ProfileActionState(notice: 'Profile photo updated.');
        ref.invalidate(userProfileProvider);
        return true;
      },
      onFailure: (failure) {
        state = ProfileActionState(failure: failure);
        return false;
      },
    );
  }

  Future<bool> removeAvatar() async {
    if (state.isSubmitting) return false;
    state = const ProfileActionState(isSubmitting: true);
    final res = await ref.read(userProfileRepositoryProvider).removeAvatar();
    return res.fold(
      onSuccess: (_) {
        state = const ProfileActionState(notice: 'Profile photo removed.');
        ref.invalidate(userProfileProvider);
        return true;
      },
      onFailure: (failure) {
        state = ProfileActionState(failure: failure);
        return false;
      },
    );
  }

  Future<bool> changePassword({required String newPassword}) async {
    if (state.isSubmitting) return false;
    state = const ProfileActionState(isSubmitting: true);
    final res = await ref
        .read(userProfileRepositoryProvider)
        .changePassword(newPassword: newPassword);
    return res.fold(
      onSuccess: (_) {
        state = const ProfileActionState(notice: 'Password updated.');
        return true;
      },
      onFailure: (failure) {
        state = ProfileActionState(failure: failure);
        return false;
      },
    );
  }
}
