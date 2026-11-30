/// Supported runtime environments for FlatMaates.
enum AppEnvironment {
  development,
  staging,
  production;

  /// Parses an environment string from `--dart-define=APP_ENV=...`.
  /// Defaults to [AppEnvironment.development] when omitted or unrecognized.
  static AppEnvironment fromString(String value) {
    switch (value.trim().toLowerCase()) {
      case 'staging':
        return AppEnvironment.staging;
      case 'production':
      case 'prod':
        return AppEnvironment.production;
      case 'development':
      case 'dev':
      default:
        return AppEnvironment.development;
    }
  }
}

/// Compile-time environment configuration injected via `--dart-define`.
///
/// Never hardcode production URLs, Supabase keys, or secrets in source code.
class EnvConfig {
  const EnvConfig({
    required this.environment,
    required this.supabaseUrl,
    required this.supabaseAnonKey,
  });

  /// Loads configuration from `--dart-define` environment variables.
  factory EnvConfig.fromDartDefine() {
    const rawEnv = String.fromEnvironment('APP_ENV', defaultValue: 'development');
    const url = String.fromEnvironment('SUPABASE_URL');
    const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

    return EnvConfig(
      environment: AppEnvironment.fromString(rawEnv),
      supabaseUrl: url,
      supabaseAnonKey: anonKey,
    );
  }

  final AppEnvironment environment;
  final String supabaseUrl;
  final String supabaseAnonKey;

  /// Whether [supabaseUrl] points to a local development host.
  bool get isLocalhostUrl {
    final lower = supabaseUrl.trim().toLowerCase();
    return lower.contains('localhost') ||
        lower.contains('127.0.0.1') ||
        lower.contains('10.0.2.2') ||
        lower.contains('0.0.0.0');
  }

  /// Whether Supabase credentials have been provided and are valid for [environment].
  ///
  /// Production builds reject empty, non-HTTPS, or localhost URLs.
  bool get isSupabaseConfigured {
    if (supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty) {
      return false;
    }
    if (isProduction) {
      final uri = Uri.tryParse(supabaseUrl.trim());
      if (uri == null || uri.scheme != 'https' || isLocalhostUrl) {
        return false;
      }
    }
    return true;
  }

  /// Human-readable reason when [isSupabaseConfigured] is false, or `null` if valid.
  String? get configurationError {
    if (supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty) {
      return 'Supabase URL or anon key is not configured.';
    }
    if (isProduction) {
      final uri = Uri.tryParse(supabaseUrl.trim());
      if (uri == null || uri.scheme != 'https') {
        return 'Production builds require an HTTPS Supabase URL.';
      }
      if (isLocalhostUrl) {
        return 'Production builds cannot use a localhost Supabase URL.';
      }
    }
    return null;
  }

  bool get isProduction => environment == AppEnvironment.production;
}
