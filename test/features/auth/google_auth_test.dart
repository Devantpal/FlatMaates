import 'dart:async';
import 'dart:io';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/data/supabase_auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGoogleAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  int googleCalls = 0;
  bool shouldFailGoogle = false;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  AuthUser? getCurrentUser() => _currentUser;

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    _currentUser = AuthUser(id: 'u-email', email: email, fullName: 'Email User');
    _controller.add(_currentUser);
    return Success(_currentUser!);
  }

  @override
  Future<Result<void>> signInWithGoogle() async {
    googleCalls++;
    if (shouldFailGoogle) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Google sign-in was cancelled.',
          developerMessage: 'access_denied',
        ),
      );
    }
    _currentUser = const AuthUser(
      id: 'u-google',
      email: 'google.user@gmail.com',
      fullName: 'Google User',
    );
    _controller.add(_currentUser);
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> signOut() async {
    _currentUser = null;
    _controller.add(null);
    return const Success<void>(null);
  }

  @override
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _currentUser = AuthUser(id: 'u-signup', email: email, fullName: fullName);
    _controller.add(_currentUser);
    return Success(_currentUser!);
  }

  void dispose() => _controller.close();
}

void main() {
  group('Google OAuth configuration & flow', () {
    test('uses exact deep-link redirect URL matching AndroidManifest', () {
      expect(
        SupabaseAuthRepository.oauthRedirectUrl,
        'com.flatmaates.flatmaates://login-callback',
      );

      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest.contains('android:scheme="com.flatmaates.flatmaates"'), isTrue);
      expect(manifest.contains('android:host="login-callback"'), isTrue);
    });

    testWidgets('LoginScreen Continue with Google launches OAuth, handles errors, and supports signOut + re-login', (tester) async {
      final repo = _FakeGoogleAuthRepository();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final googleBtn = find.text('Continue with Google');
      expect(googleBtn, findsOneWidget);

      await tester.tap(googleBtn);
      await tester.pumpAndSettle();

      expect(repo.googleCalls, 1);
      expect(repo.getCurrentUser()?.email, 'google.user@gmail.com');
      expect(repo.getCurrentUser()?.fullName, 'Google User');

      // Logout clears session, then re-login works again.
      await repo.signOut();
      expect(repo.getCurrentUser(), isNull);

      repo.shouldFailGoogle = true;
      await tester.tap(googleBtn);
      await tester.pumpAndSettle();
      expect(find.text('Google sign-in was cancelled.'), findsOneWidget);

      repo.shouldFailGoogle = false;
      await tester.tap(googleBtn);
      await tester.pumpAndSettle();
      expect(repo.googleCalls, 3);
      expect(repo.getCurrentUser()?.id, 'u-google');
    });
  });
}
