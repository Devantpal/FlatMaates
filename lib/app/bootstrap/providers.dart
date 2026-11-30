import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/app_environment.dart';
import '../../core/network/network_info.dart';
import '../../core/security/secure_storage_service.dart';
import '../../data/local/database.dart';
import '../../data/remote/supabase_client.dart';

/// Runtime environment configuration provider.
final envConfigProvider = Provider<EnvConfig>((ref) {
  return EnvConfig.fromDartDefine();
});

/// Local Drift SQLite database provider.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() {
    db.close();
  });
  return db;
});

/// Secure local storage provider.
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return FlutterSecureStorageService();
});

/// Network reachability provider.
final networkInfoProvider = Provider<NetworkInfo>((ref) {
  final env = ref.watch(envConfigProvider);
  final host = Uri.tryParse(env.supabaseUrl.trim())?.host ?? '';
  return DefaultNetworkInfo(host: host);
});

/// Nullable Supabase client provider (null when backend env vars are not set).
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  return SupabaseService.clientOrNull;
});
