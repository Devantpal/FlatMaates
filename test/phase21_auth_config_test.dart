import 'package:flatmaates/core/constants/app_environment.dart';
import 'package:flatmaates/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Phase 21 Auth & Environment Configuration', () {
    test('rejects missing config, localhost, HTTP, and secret keys in production', () {
      const empty = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: '',
        supabaseAnonKey: '',
      );
      expect(empty.isSupabaseConfigured, isFalse);

      const httpUrl = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'http://qhffrpqgsjvvqjetfenc.supabase.co',
        supabaseAnonKey: 'sb_publishable_demo_key_12345',
      );
      expect(httpUrl.isSupabaseConfigured, isFalse);

      const localhost = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://localhost:54321',
        supabaseAnonKey: 'sb_publishable_demo_key_12345',
      );
      expect(localhost.isSupabaseConfigured, isFalse);

      const secretKey = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://qhffrpqgsjvvqjetfenc.supabase.co',
        supabaseAnonKey: 'sb_secret_not_allowed_in_client',
      );
      expect(secretKey.isSupabaseConfigured, isFalse);
    });

    test('accepts valid HTTPS Supabase URL and publishable key and produces secret-free diagnostics', () {
      const valid = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://qhffrpqgsjvvqjetfenc.supabase.co',
        supabaseAnonKey: 'sb_publishable_example_public_key',
      );
      expect(valid.isSupabaseConfigured, isTrue);
      final diag = valid.safeDiagnostics(authClientAvailable: true);
      expect(diag['supabaseUrlPresent'], isTrue);
      expect(diag['supabaseUrlValid'], isTrue);
      expect(diag['publishableKeyPresent'], isTrue);
      expect(diag['publishableKeyFormatValid'], isTrue);
      expect(diag['environment'], 'production');
      expect(diag['authClientAvailable'], isTrue);
      expect(diag.toString().contains('sb_publishable'), isFalse);
    });

    test('null SupabaseClient returns CONFIGURATION_ERROR and never Invalid credentials', () async {
      const repo = SupabaseAuthRepository(null);
      final signInRes = await repo.signIn(
        email: 'user@example.com',
        password: 'password123',
      );
      expect(signInRes.isFailure, isTrue);
      expect(
        signInRes.failureOrNull!.userMessage,
        'Authentication service is not configured.',
      );
      expect(signInRes.failureOrNull!.code, 'CONFIGURATION_ERROR');
    });
  });
}
