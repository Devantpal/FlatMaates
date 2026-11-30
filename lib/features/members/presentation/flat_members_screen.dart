import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/membership_models.dart';
import 'members_providers.dart';

class FlatMembersScreen extends ConsumerWidget {
  const FlatMembersScreen({required this.flatId, super.key});

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final actionState = ref.watch(membersControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    return Scaffold(
      appBar: AppBar(title: const Text('Flat Members')),
      body: Column(
        children: [
          if (actionState.failure != null)
            MaterialBanner(
              content: Text(actionState.failure!.userMessage),
              actions: [
                TextButton(
                  onPressed: () =>
                      ref.read(membersControllerProvider.notifier).clearError(),
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: membersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(
                child: Text(
                  err is AppFailure ? err.userMessage : 'Unable to load members.',
                ),
              ),
              data: (members) {
                final activeMembers =
                    members.where((m) => m.status.isActive).toList();
                final currentMember = activeMembers
                    .where((m) => m.userId == currentUserId)
                    .firstOrNull;
                final isOwner = currentMember?.role == FlatRole.owner;
                final isAdmin = currentMember?.role == FlatRole.admin;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ...members.map((member) {
                      final isSelf = member.userId == currentUserId;
                      final canManage = member.status.isActive &&
                          !isSelf &&
                          (isOwner ||
                              (isAdmin && member.role == FlatRole.member));

                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              member.fullName.isNotEmpty
                                  ? member.fullName[0].toUpperCase()
                                  : '?',
                            ),
                          ),
                          title: Text(
                            '${member.fullName}${isSelf ? ' (You)' : ''}',
                          ),
                          subtitle: Text(
                            '${member.role.dbValue} • ${member.status.dbValue}',
                          ),
                          trailing: canManage
                              ? PopupMenuButton<String>(
                                  onSelected: (value) async {
                                    final ctrl = ref.read(
                                      membersControllerProvider.notifier,
                                    );
                                    if (value == 'make_admin') {
                                      await ctrl.changeRole(
                                        flatId: flatId,
                                        memberId: member.id,
                                        newRole: FlatRole.admin,
                                      );
                                    } else if (value == 'make_member') {
                                      await ctrl.changeRole(
                                        flatId: flatId,
                                        memberId: member.id,
                                        newRole: FlatRole.member,
                                      );
                                    } else if (value == 'transfer_owner') {
                                      await ctrl.transferOwnership(
                                        flatId: flatId,
                                        targetMemberId: member.id,
                                      );
                                    } else if (value == 'remove') {
                                      await ctrl.removeMember(
                                        flatId: flatId,
                                        memberId: member.id,
                                      );
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (isOwner && member.role != FlatRole.admin)
                                      const PopupMenuItem(
                                        value: 'make_admin',
                                        child: Text('Promote to Admin'),
                                      ),
                                    if (isOwner && member.role == FlatRole.admin)
                                      const PopupMenuItem(
                                        value: 'make_member',
                                        child: Text('Demote to Member'),
                                      ),
                                    if (isOwner && member.role != FlatRole.owner)
                                      const PopupMenuItem(
                                        value: 'transfer_owner',
                                        child: Text('Transfer Ownership'),
                                      ),
                                    const PopupMenuItem(
                                      value: 'remove',
                                      child: Text('Remove from Flat'),
                                    ),
                                  ],
                                )
                              : null,
                        ),
                      );
                    }),
                    if (currentMember != null) ...[
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        onPressed: actionState.isLoading
                            ? null
                            : () async {
                                final ok = await ref
                                    .read(membersControllerProvider.notifier)
                                    .leaveFlat(flatId);
                                if (ok && context.mounted) {
                                  context.go(AppRoutes.flats);
                                }
                              },
                        icon: const Icon(Icons.exit_to_app),
                        label: const Text('Leave Flat'),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
