import 'dart:async';
import 'dart:io';

import 'package:flatmaates/core/constants/app_environment.dart';
import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/errors/supabase_error_mapper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  group('EnvConfig production hardening', () {
    test('rejects localhost and http URLs in production', () {
      const localhostProd = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://localhost:54321',
        supabaseAnonKey: 'test-anon-key',
      );
      expect(localhostProd.isSupabaseConfigured, isFalse);
      expect(localhostProd.configurationError, contains('localhost'));

      const httpProd = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'http://example.supabase.co',
        supabaseAnonKey: 'test-anon-key',
      );
      expect(httpProd.isSupabaseConfigured, isFalse);
      expect(httpProd.configurationError, contains('HTTPS'));
    });

    test('accepts valid HTTPS URL in production', () {
      const validProd = EnvConfig(
        environment: AppEnvironment.production,
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'test-anon-key',
      );
      expect(validProd.isSupabaseConfigured, isTrue);
      expect(validProd.configurationError, isNull);
    });
  });

  group('SupabaseErrorMapper hardening', () {
    test('maps TimeoutException and SocketException to NetworkError', () {
      final timeoutFailure = SupabaseErrorMapper.map(
        TimeoutException('timed out'),
        StackTrace.current,
        context: 'test',
      );
      expect(timeoutFailure, isA<NetworkError>());
      expect(timeoutFailure.userMessage, contains('timed out'));

      final socketFailure = SupabaseErrorMapper.map(
        const SocketException('Failed host lookup'),
        StackTrace.current,
        context: 'test',
      );
      expect(socketFailure, isA<NetworkError>());
    });

    test('maps 401, 404, 429, 503 PostgrestExceptions safely', () {
      final unauth = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'JWT expired', code: 'PGRST301'),
        StackTrace.current,
        context: 'test',
      );
      expect(unauth, isA<AuthenticationError>());

      final notFound = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: '0 rows', code: 'PGRST116'),
        StackTrace.current,
        context: 'test',
      );
      expect(notFound, isA<ValidationError>());

      final rateLimit = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'rate limit', code: '429'),
        StackTrace.current,
        context: 'test',
      );
      expect(rateLimit, isA<NetworkError>());
      expect(rateLimit.userMessage, contains('Too many requests'));

      final unavailable = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'bad gateway', code: '503'),
        StackTrace.current,
        context: 'test',
      );
      expect(unavailable, isA<NetworkError>());
      expect(unavailable.userMessage, contains('temporarily unavailable'));
    });
  });
}
