import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import 'flat_providers.dart';

class FlatDetailScreen extends ConsumerWidget {
  const FlatDetailScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flatAsync = ref.watch(flatDetailProvider(flatId));

    return Scaffold(
      appBar: AppBar(title: const Text('Flat Workspace')),
      body: flatAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) {
          final msg = err is AppFailure
              ? err.userMessage
              : 'Unable to load flat details.';
          return Center(child: Text(msg));
        },
        data: (flat) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      flat.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (flat.description != null) ...[
                      const SizedBox(height: 8),
                      Text(flat.description!),
                    ],
                    const SizedBox(height: 8),
                    Chip(label: Text('Status: ${flat.status.dbValue}')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.tune_outlined),
                    title: const Text('Flat Settings'),
                    subtitle: const Text('Manage roles, ownership, and leave flat'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/settings'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.people_outline),
                    title: const Text('Members & Roles'),
                    subtitle: const Text('View flatmates, roles, and ownership'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/members'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.person_add_outlined),
                    title: const Text('Invite Flatmates'),
                    subtitle: const Text('Generate or revoke secure invite codes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/invite'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.event_available_outlined),
                    title: const Text('Member Presence'),
                    subtitle: const Text('Track ACTIVE, AWAY, and LEFT date ranges'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/presence'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet_outlined),
                    title: const Text('Balances & Reconciliation'),
                    subtitle: const Text('View outstanding balances and settle up'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/balances'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: const Text('Monthly Statements'),
                    subtitle: const Text('View monthly closing summaries and history'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/statements'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Settlement History'),
                    subtitle: const Text('View, complete, or cancel settlements'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/settlements'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet),
                    title: const Text('Personal Ledger'),
                    subtitle: const Text(
                      'Track money exchanged privately between flatmates.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/flats/$flatId/personal-ledger'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
