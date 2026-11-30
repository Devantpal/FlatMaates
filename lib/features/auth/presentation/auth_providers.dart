import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Provides the [AuthRepository] backed by Supabase Auth.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRepository(client);
});

/// Authoritative stream of the authenticated user from [AuthRepository].
final authStateStreamProvider = StreamProvider<AuthUser?>((ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.getCurrentUser();
  yield* repo.authStateChanges();
});

/// UI state for imperative auth actions (sign in, sign up, sign out).
final class AuthActionState {
  const AuthActionState({
    this.isLoading = false,
    this.failure,
  });

  final bool isLoading;
  final AppFailure? failure;

  AuthActionState copyWith({
    bool? isLoading,
    AppFailure? failure,
    bool clearFailure = false,
  }) {
    return AuthActionState(
      isLoading: isLoading ?? this.isLoading,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

/// ViewModel handling authentication actions via [AuthRepository].
class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final result = await ref.read(authRepositoryProvider).signIn(
          email: email,
          password: password,
        );
    return result.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final result = await ref.read(authRepositoryProvider).signUp(
          fullName: fullName,
          email: email,
          password: password,
        );
    return result.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final result = await ref.read(authRepositoryProvider).signInWithGoogle();
    return result.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
        return true;
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
        return false;
      },
    );
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, clearFailure: true);
    final result = await ref.read(authRepositoryProvider).signOut();
    if (ref.read(supabaseClientProvider) != null) {
      try {
        await ref.read(appDatabaseProvider).clearUserCaches();
      } catch (_) {
        // Keep sign-out non-blocking if local cache cleanup fails.
      }
    }
    result.fold(
      onSuccess: (_) {
        state = state.copyWith(isLoading: false, clearFailure: true);
      },
      onFailure: (failure) {
        state = state.copyWith(isLoading: false, failure: failure);
      },
    );
  }

  void clearError() {
    if (state.failure != null) {
      state = state.copyWith(clearFailure: true);
    }
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);
