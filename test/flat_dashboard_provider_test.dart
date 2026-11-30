import 'dart:convert';

import 'package:flatmaates/core/security/secure_storage_service.dart';
import 'package:flatmaates/features/flat_dashboard/data/supabase_flat_dashboard_repository.dart';
import 'package:flatmaates/features/flat_dashboard/domain/flat_dashboard_models.dart';
import 'package:flatmaates/features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySecureStorage implements SecureStorageService {
  final Map<String, String> data = {};

  @override
  Future<void> delete({required String key}) async => data.remove(key);

  @override
  Future<void> deleteAll() async => data.clear();

  @override
  Future<String?> read({required String key}) async => data[key];

  @override
  Future<void> write({required String key, required String value}) async =>
      data[key] = value;
}

void main() {
  test('LastSelectedFlatStore scopes selected flat by userId', () async {
    final storage = _InMemorySecureStorage();
    final store = LastSelectedFlatStore(storage);

    await store.write('user-a', 'flat-1');
    await store.write('user-b', 'flat-2');

    expect(await store.read('user-a'), 'flat-1');
    expect(await store.read('user-b'), 'flat-2');

    await store.clear('user-a');
    expect(await store.read('user-a'), isNull);
    expect(await store.read('user-b'), 'flat-2');
  });

  test('FlatDashboardSummary JSON round-trip preserves offline cache flag', () {
    const summary = FlatDashboardSummary(
      flatId: 'f1',
      flatName: 'Test Flat',
      flatStatus: 'ACTIVE',
      callerMemberId: 'm1',
      callerRole: 'MEMBER',
      activeMembersCount: 2,
      totalMembersCount: 2,
      currentMonthExpensePaise: 50000,
      lastMonthExpensePaise: 40000,
      averageMonthlyExpensePaise: 45000,
      completedMonthsCount: 2,
      monthlySeries: [],
      sharedBalancePaise: -15000,
      pendingApprovalsCount: 1,
      pendingSettlementsCount: 0,
      pendingPersonalRepaymentsCount: 0,
      finalizedStatementsCount: 0,
      personalGivenPaise: 10000,
      personalReceivedPaise: 5000,
      personalNetPaise: 5000,
      personalOwedToYouPaise: 5000,
      personalYouOwePaise: 0,
      recentExpenses: [],
      recentPersonalActivity: [],
    );

    final decoded = FlatDashboardSummary.fromJson(
      jsonDecode(jsonEncode(summary.toJson())) as Map<String, dynamic>,
      isFromCache: true,
    );

    expect(decoded.flatId, 'f1');
    expect(decoded.flatName, 'Test Flat');
    expect(decoded.sharedBalancePaise, -15000);
    expect(decoded.personalNetPaise, 5000);
    expect(decoded.isFromCache, isTrue);
  });

  test('SupabaseFlatDashboardRepository fails cleanly when unauthenticated', () async {
    final repo = SupabaseFlatDashboardRepository(null, _InMemorySecureStorage());
    final res = await repo.getDashboardSummary('f1');
    expect(res.isFailure, isTrue);
  });
}
