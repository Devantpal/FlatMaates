import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../app/bootstrap/providers.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/bills/presentation/bill_instances_providers.dart';
import '../../features/bills/presentation/recurring_bills_providers.dart';
import '../../features/expenses/presentation/expenses_providers.dart';
import '../../features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import '../../features/notifications/providers/notifications_providers.dart';
import '../../features/personal_ledger/providers/personal_repayments_providers.dart';
import '../../features/personal_ledger/providers/personal_transactions_providers.dart';
import '../../features/settlements/presentation/member_outstanding_balances_providers.dart';
import '../../features/settlements/presentation/settlements_providers.dart';

/// Subscribes to Supabase Realtime changes scoped to the authenticated user
/// and active [flatId], invalidating authoritative Riverpod providers on change.
///
/// Realtime payloads are never treated as financial truth; PostgreSQL remains
/// authoritative and providers refetch cleanly.
final flatRealtimeSyncProvider =
    Provider.family<void, String>((ref, flatId) {
  final client = ref.watch(supabaseClientProvider);
  final user = ref.watch(authStateStreamProvider).value;
  if (client == null || user == null || flatId.isEmpty) return;

  Timer? debounce;
  void scheduleRefresh() {
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 250), () {
      ref.invalidate(flatDashboardProvider(flatId));
      ref.invalidate(flatExpensesProvider(flatId));
      ref.invalidate(outstandingBalancesForFlatProvider(flatId));
      ref.invalidate(flatSettlementsProvider(flatId));
      ref.invalidate(personalBalancesProvider(flatId));
      ref.invalidate(flatPersonalTransactionsProvider(flatId));
      ref.invalidate(personalRepaymentsProvider(flatId));
      ref.invalidate(personalOutstandingBalancesProvider(flatId));
      ref.invalidate(flatRecurringBillsProvider(flatId));
      ref.invalidate(flatBillInstancesProvider(flatId));
      ref.invalidate(notificationsProvider);
    });
  }

  final channel = client.channel('flat-sync-${user.id}-$flatId');

  const flatTables = [
    'expenses',
    'expense_splits',
    'ledger_entries',
    'settlements',
    'personal_transactions',
    'personal_repayments',
    'bill_instances',
    'recurring_bills',
    'expense_drafts',
  ];

  for (final table in flatTables) {
    channel.onPostgresChanges(
      event: sb.PostgresChangeEvent.all,
      schema: 'public',
      table: table,
      filter: sb.PostgresChangeFilter(
        type: sb.PostgresChangeFilterType.eq,
        column: 'flat_id',
        value: flatId,
      ),
      callback: (_) => scheduleRefresh(),
    );
  }

  channel.onPostgresChanges(
    event: sb.PostgresChangeEvent.all,
    schema: 'public',
    table: 'notifications',
    filter: sb.PostgresChangeFilter(
      type: sb.PostgresChangeFilterType.eq,
      column: 'user_id',
      value: user.id,
    ),
    callback: (_) => scheduleRefresh(),
  );

  channel.subscribe();

  ref.onDispose(() {
    debounce?.cancel();
    channel.unsubscribe();
  });
});
