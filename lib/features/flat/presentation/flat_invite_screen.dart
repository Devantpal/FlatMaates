import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/flat_models.dart';
import 'flat_providers.dart';

class FlatInviteScreen extends ConsumerWidget {
  const FlatInviteScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actionState = ref.watch(flatControllerProvider);
    final invitesAsync = ref.watch(flatInvitesProvider(flatId));

    return Scaffold(
      appBar: AppBar(title: const Text('Flat Invites')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          FilledButton.icon(
            onPressed: actionState.isLoading
                ? null
                : () => ref
                    .read(flatControllerProvider.notifier)
                    .createInvite(flatId: flatId),
            icon: const Icon(Icons.vpn_key_outlined),
            label: const Text('Generate Invite Code'),
          ),
          if (actionState.failure != null) ...[
            const SizedBox(height: 12),
            Text(
              actionState.failure!.userMessage,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          if (actionState.lastCreatedInvite != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New Invite Code (shown once)',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            actionState.lastCreatedInvite!.rawCode,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy code',
                          icon: const Icon(Icons.copy),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(
                                text: actionState.lastCreatedInvite!.rawCode,
                              ),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Invite code copied')),
                            );
                          },
                        ),
                      ],
                    ),
                    Text(
                      'Max uses: ${actionState.lastCreatedInvite!.maxUses}',
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Active & Past Invites',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          invitesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text(
              err is AppFailure ? err.userMessage : 'Unable to load invites.',
            ),
            data: (invites) {
              if (invites.isEmpty) {
                return const Text('No invites generated yet.');
              }
              return Column(
                children: invites.map((inv) {
                  return Card(
                    child: ListTile(
                      title: Text('Status: ${inv.status.dbValue}'),
                      subtitle: Text(
                        'Used ${inv.usedCount}/${inv.maxUses} • Expires ${inv.expiresAt.toLocal().toString().split('.').first}',
                      ),
                      trailing: inv.status == InviteStatus.active
                          ? TextButton(
                              onPressed: actionState.isLoading
                                  ? null
                                  : () => ref
                                      .read(flatControllerProvider.notifier)
                                      .revokeInvite(
                                        flatId: flatId,
                                        inviteId: inv.id,
                                      ),
                              child: const Text('Revoke'),
                            )
                          : null,
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
