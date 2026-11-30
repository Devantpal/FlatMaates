import 'dart:async';

import 'package:flatmaates/app/app.dart';
import 'package:flatmaates/app/bootstrap/providers.dart';
import 'package:flatmaates/core/constants/app_environment.dart';
import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/widgets/flatmaates_logo.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  AuthUser? _current;
  bool failNextSignIn = false;
  int googleSignInCalls = 0;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  @override
  AuthUser? getCurrentUser() => _current;

  @override
  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  }) async {
    if (failNextSignIn) {
      return const Failure<AuthUser>(
        AuthenticationError(
          userMessage: 'Invalid email or password.',
          developerMessage: 'Fake failure',
        ),
      );
    }
    _current = AuthUser(id: 'u1', email: email, fullName: 'Test User');
    _controller.add(_current);
    return Success<AuthUser>(_current!);
  }

  @override
  Future<Result<void>> signInWithGoogle() async {
    googleSignInCalls++;
    return const Success<void>(null);
  }

  @override
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _current = AuthUser(id: 'u2', email: email, fullName: fullName);
    _controller.add(_current);
    return Success<AuthUser>(_current!);
  }

  @override
  Future<Result<void>> signOut() async {
    _current = null;
    _controller.add(null);
    return const Success<void>(null);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  const testConfig = EnvConfig(
    environment: AppEnvironment.staging,
    supabaseUrl: '',
    supabaseAnonKey: '',
  );

  testWidgets('Unauthenticated user sees LoginScreen and can sign in to Home', (
    tester,
  ) async {
    final fakeRepo = _FakeAuthRepository();
    addTearDown(fakeRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(testConfig),
          authRepositoryProvider.overrideWithValue(fakeRepo),
          myFlatsProvider.overrideWith((ref) async => const <Flat>[]),
        ],
        child: const FlatMaatesApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to your shared flat ledger'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'devant@flatmaates.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Test User'), findsOneWidget);
    expect(find.text('Create Flat'), findsOneWidget);
    expect(find.text('Join Flat'), findsOneWidget);

    // Sign out returns to LoginScreen
    await tester.tap(find.byTooltip('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to your shared flat ledger'), findsOneWidget);
  });

  testWidgets('User can navigate to RegisterScreen, validate mismatch, and register', (
    tester,
  ) async {
    final fakeRepo = _FakeAuthRepository();
    addTearDown(fakeRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(testConfig),
          authRepositoryProvider.overrideWithValue(fakeRepo),
          myFlatsProvider.overrideWith((ref) async => const <Flat>[]),
        ],
        child: const FlatMaatesApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();

    expect(find.text('Join FlatMaates'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'Aarav Sharma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'aarav@flatmaates.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'securePass1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password'),
      'mismatchPass',
    );

    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password'),
      'securePass1',
    );
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome, Aarav Sharma'), findsOneWidget);
  });

  testWidgets('Login screen renders FlatMaatesLogo and Continue with Google',
      (tester) async {
    final fakeRepo = _FakeAuthRepository();
    addTearDown(fakeRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(
            const EnvConfig(
              environment: AppEnvironment.development,
              supabaseUrl: '',
              supabaseAnonKey: '',
            ),
          ),
          authRepositoryProvider.overrideWithValue(fakeRepo),
          myFlatsProvider.overrideWith((ref) async => const <Flat>[]),
        ],
        child: const FlatMaatesApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FlatMaatesLogo), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();

    expect(fakeRepo.googleSignInCalls, 1);
  });
}
