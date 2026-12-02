import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/app_logger.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Supabase-backed implementation of [AuthRepository].
final class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  /// Deep-link callback URI registered in AndroidManifest and Supabase Auth.
  static const String oauthRedirectUrl =
      'com.flatmaates.flatmaates://login-callback';

  final sb.SupabaseClient? _client;

  @override
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<AuthUser>(
        AuthenticationError(
          userMessage: 'Authentication service is not configured.',
          developerMessage: 'SupabaseClient is null during signUp.',
          code: 'CONFIGURATION_ERROR',
        ),
      );
    }

    try {
      final response = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      final user = response.user;
      if (user == null) {
        return const Failure<AuthUser>(
          AuthenticationError(
            userMessage: 'Unable to complete registration. Please try again.',
            developerMessage: 'Supabase signUp returned null user.',
          ),
        );
      }
      return Success<AuthUser>(_mapUser(user));
    } on sb.AuthException catch (e, st) {
      return Failure<AuthUser>(_mapAuthException(e, st));
    } on TimeoutException catch (e, st) {
      AppLogger.warning('Timeout during signUp', error: e, stackTrace: st);
      return Failure<AuthUser>(
        NetworkError(
          userMessage:
              'The request timed out. Please check your connection and try again.',
          developerMessage: e.message ?? 'TimeoutException',
          code: 'TIMEOUT',
          cause: e,
          stackTrace: st,
        ),
      );
    } on SocketException catch (e, st) {
      AppLogger.warning('Network error during signUp', error: e, stackTrace: st);
      return Failure<AuthUser>(
        NetworkError(developerMessage: e.message, cause: e, stackTrace: st),
      );
    } catch (e, st) {
      AppLogger.error('Unexpected error during signUp', error: e, stackTrace: st);
      return Failure<AuthUser>(
        UnknownError(
          userMessage: 'Unable to sign up right now. Please try again.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null) {
      return const Failure<AuthUser>(
        AuthenticationError(
          userMessage: 'Authentication service is not configured.',
          developerMessage: 'SupabaseClient is null during signIn.',
          code: 'CONFIGURATION_ERROR',
        ),
      );
    }

    try {
      final response = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) {
        return const Failure<AuthUser>(
          AuthenticationError(
            userMessage: 'Invalid email or password.',
            developerMessage: 'Supabase signInWithPassword returned null user.',
          ),
        );
      }
      return Success<AuthUser>(_mapUser(user));
    } on sb.AuthException catch (e, st) {
      return Failure<AuthUser>(_mapAuthException(e, st));
    } on TimeoutException catch (e, st) {
      AppLogger.warning('Timeout during signUp', error: e, stackTrace: st);
      return Failure<AuthUser>(
        NetworkError(
          userMessage:
              'The request timed out. Please check your connection and try again.',
          developerMessage: e.message ?? 'TimeoutException',
          code: 'TIMEOUT',
          cause: e,
          stackTrace: st,
        ),
      );
    } on SocketException catch (e, st) {
      AppLogger.warning('Network error during signIn', error: e, stackTrace: st);
      return Failure<AuthUser>(
        NetworkError(developerMessage: e.message, cause: e, stackTrace: st),
      );
    } catch (e, st) {
      AppLogger.error('Unexpected error during signIn', error: e, stackTrace: st);
      return Failure<AuthUser>(
        UnknownError(
          userMessage: 'Unable to sign in right now. Please try again.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<void>> signInWithGoogle() async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Authentication service is not configured.',
          developerMessage: 'SupabaseClient is null during signInWithGoogle.',
        ),
      );
    }

    try {
      final launched = await client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: oauthRedirectUrl,
      );
      if (!launched) {
        return const Failure<void>(
          AuthenticationError(
            userMessage:
                'Google sign-in could not be opened or was cancelled.',
            developerMessage: 'signInWithOAuth(google) returned false.',
          ),
        );
      }
      return const Success<void>(null);
    } on sb.AuthException catch (e, st) {
      return Failure<void>(_mapAuthException(e, st));
    } on SocketException catch (e, st) {
      AppLogger.warning(
        'Network error during Google sign-in',
        error: e,
        stackTrace: st,
      );
      return Failure<void>(
        NetworkError(developerMessage: e.message, cause: e, stackTrace: st),
      );
    } catch (e, st) {
      AppLogger.error(
        'Unexpected error during Google sign-in',
        error: e,
        stackTrace: st,
      );
      return Failure<void>(
        UnknownError(
          userMessage: 'Unable to sign in with Google right now.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<void>> signOut() async {
    final client = _client;
    if (client == null) {
      return const Success<void>(null);
    }

    try {
      await client.auth.signOut();
      return const Success<void>(null);
    } on sb.AuthException catch (e, st) {
      return Failure<void>(_mapAuthException(e, st));
    } on SocketException catch (e, st) {
      return Failure<void>(
        NetworkError(developerMessage: e.message, cause: e, stackTrace: st),
      );
    } catch (e, st) {
      AppLogger.error('Unexpected error during signOut', error: e, stackTrace: st);
      return Failure<void>(
        UnknownError(
          userMessage: 'Unable to sign out. Please try again.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  AuthUser? getCurrentUser() {
    final user = _client?.auth.currentUser;
    return user == null ? null : _mapUser(user);
  }

  @override
  Stream<AuthUser?> authStateChanges() {
    final client = _client;
    if (client == null) {
      return Stream<AuthUser?>.value(null);
    }
    return client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      return user == null ? null : _mapUser(user);
    });
  }

  AuthUser _mapUser(sb.User user) {
    final meta = user.userMetadata;
    final rawName = meta?['full_name'] ?? meta?['name'];
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      fullName: rawName is String ? rawName : null,
    );
  }

  AppFailure _mapAuthException(sb.AuthException error, StackTrace stackTrace) {
    AppLogger.warning(
      'Supabase AuthException (${error.statusCode}): ${error.message}',
      name: 'SupabaseAuthRepository',
      error: error,
      stackTrace: stackTrace,
    );

    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid email or password')) {
      return AuthenticationError(
        userMessage: 'Invalid email or password.',
        developerMessage: error.message,
        code: 'INVALID_CREDENTIALS',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('already registered') || msg.contains('already exists')) {
      return AuthenticationError(
        userMessage: 'An account with this email already exists.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('password') &&
        (msg.contains('weak') || msg.contains('least'))) {
      return ValidationError(
        userMessage: 'Please choose a stronger password (at least 8 characters).',
        developerMessage: error.message,
        code: error.statusCode ?? 'WEAK_PASSWORD',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('session') || msg.contains('expired') || msg.contains('jwt')) {
      return AuthenticationError(
        userMessage: 'Your session has expired. Please sign in again.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('provider is not enabled') ||
        msg.contains('unsupported provider')) {
      return AuthenticationError(
        userMessage: 'Google sign-in is not enabled on the server yet.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('access_denied') || msg.contains('cancel')) {
      return AuthenticationError(
        userMessage: 'Google sign-in was cancelled.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('identity_already_exists') ||
        msg.contains('manual_linking') ||
        msg.contains('link')) {
      return AuthenticationError(
        userMessage:
            'This email is already linked to another sign-in method. Sign in with your email and password first.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('redirect') || msg.contains('oauth')) {
      return AuthenticationError(
        userMessage: 'Google sign-in could not be completed. Please try again.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('email not confirmed') || msg.contains('not confirmed')) {
      return AuthenticationError(
        userMessage: 'Please verify your email address before signing in.',
        developerMessage: error.message,
        code: error.statusCode,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (error.statusCode == '429' ||
        msg.contains('rate limit') ||
        msg.contains('too many requests')) {
      return NetworkError(
        userMessage:
            'Too many authentication attempts. Please wait a few minutes and try again.',
        developerMessage: error.message,
        code: error.statusCode ?? '429',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (error.statusCode == '500' ||
        error.statusCode == '502' ||
        error.statusCode == '503') {
      return NetworkError(
        userMessage:
            'Authentication service is temporarily unavailable. Please try again shortly.',
        developerMessage: error.message,
        code: error.statusCode ?? '503',
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (msg.contains('network') || msg.contains('socket') || msg.contains('timeout')) {
      return NetworkError(
        developerMessage: error.message,
        cause: error,
        stackTrace: stackTrace,
      );
    }

    return AuthenticationError(
      userMessage: 'Authentication failed. Please try again.',
      developerMessage: error.message,
      code: error.statusCode,
      cause: error,
      stackTrace: stackTrace,
    );
  }
}
