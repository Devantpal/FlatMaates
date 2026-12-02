import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_environment.dart';
import '../../core/utils/app_logger.dart';

/// Manages Supabase initialization and client access.
///
/// Never embeds service-role credentials. Uses only public anon key + RLS.
final class SupabaseService {
  const SupabaseService._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  /// Initializes Supabase when [EnvConfig.isSupabaseConfigured] is true.
  ///
  /// In local-only development or widget tests without `--dart-define` keys,
  /// initialization is skipped safely and logged.
  static Future<void> initialize(EnvConfig config) async {
    if (_initialized) return;

    if (!config.isSupabaseConfigured) {
      AppLogger.warning(
        'Supabase configuration invalid or missing: ${config.safeDiagnostics(authClientAvailable: false)}',
        name: 'SupabaseService',
      );
      return;
    }

    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabaseAnonKey,
    );
    _initialized = true;
    AppLogger.info(
      'Supabase initialized: ${config.safeDiagnostics(authClientAvailable: true)}',
      name: 'SupabaseService',
    );
  }

  /// Returns the initialized [SupabaseClient], or `null` if not configured.
  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;
}
