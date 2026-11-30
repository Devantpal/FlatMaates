import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/security/secure_storage_service.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/supabase_flat_dashboard_repository.dart';
import '../domain/flat_dashboard_models.dart';
import '../domain/flat_dashboard_repository.dart';

final flatDashboardRepositoryProvider = Provider<FlatDashboardRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final storage = ref.watch(secureStorageProvider);
  return SupabaseFlatDashboardRepository(client, storage);
});

final flatDashboardProvider =
    FutureProvider.family<FlatDashboardSummary, String>(
  (ref, flatId) async {
    // Re-evaluate when the authenticated user changes so state never leaks across accounts.
    ref.watch(authStateStreamProvider);
    final result = await ref
        .read(flatDashboardRepositoryProvider)
        .getDashboardSummary(flatId);
    return result.fold(
      onSuccess: (summary) => summary,
      onFailure: (failure) => throw failure,
    );
  },
  retry: (_, _) => null,
);

/// Persists the user's last selected flat ID scoped strictly by userId.
final lastSelectedFlatStorageProvider = Provider<LastSelectedFlatStore>((ref) {
  return LastSelectedFlatStore(ref.watch(secureStorageProvider));
});

final class LastSelectedFlatStore {
  const LastSelectedFlatStore(this._storage);

  final SecureStorageService _storage;

  static String _key(String userId) => 'selected_flat_$userId';

  Future<String?> read(String userId) async {
    try {
      return await _storage.read(key: _key(userId));
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String userId, String flatId) async {
    try {
      await _storage.write(key: _key(userId), value: flatId);
    } catch (_) {}
  }

  Future<void> clear(String userId) async {
    try {
      await _storage.delete(key: _key(userId));
    } catch (_) {}
  }
}
