import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/domain/membership_models.dart';
import '../../members/presentation/members_providers.dart';
import 'flat_providers.dart';

/// Flat Settings / Manage Flat screen: Flat Information, Members & Roles,
/// Ownership Transfer, Remove Member, and Leave Flat.
class FlatSettingsScreen extends ConsumerWidget {
  const FlatSettingsScreen({
    required this.flatId,
    super.key,
  });

  final String flatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flatAsync = ref.watch(flatDetailProvider(flatId));
    final membersAsync = ref.watch(flatMembersProvider(flatId));
    final membersAction = ref.watch(membersControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    return AppScaffold(
      flatId: flatId,
      title: 'Flat Settings',
      showBack: true,
      currentTab: AppNavTab.hub,
      body: flatAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: AppLoadingState(itemCount: 3),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: AppErrorState(
            message: err is AppFailure
                ? err.userMessage
                : 'Unable to load flat settings.',
            onRetry: () => ref.invalidate(flatDetailProvider(flatId)),
          ),
        ),
        data: (flat) {
          final members = membersAsync.value ?? const <FlatMember>[];
          final activeMembers =
              members.where((m) => m.status.isActive).toList(growable: false);
          final currentMember = activeMembers
              .where((m) => m.userId == currentUserId)
              .firstOrNull;
          final isOwner = currentMember?.role.isOwner ?? false;
          final isAdmin = currentMember?.role.isAdmin ?? false;
          final ownerCount =
              activeMembers.where((m) => m.role.isOwner).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              14,
              AppSpacing.pageHorizontal,
              28,
            ),
            children: [
              // 1. Flat Information
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Flat Information',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _InfoRow(label: 'Flat Name', value: flat.name),
                    const Divider(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoRow(label: 'Flat ID', value: flat.id),
                        ),
                        IconButton(
                          tooltip: 'Copy Flat ID',
                          icon: const Icon(Icons.copy_outlined, size: 18),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: flat.id));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Flat ID copied to clipboard.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Status',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMutedOf(context),
                          ),
                        ),
                        AppStatusText(
                          label: flat.status.dbValue,
                          kind: AppStatusKind.active,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Members & Roles
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Members (${activeMembers.length})',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimaryOf(context),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push('/flats/$flatId/members'),
                          child: const Text('Manage Members'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...activeMembers.map((member) {
                      final isSelf = member.userId == currentUserId;
                      final canChangeRole = isOwner && !isSelf;
                      final canRemove = !isSelf &&
                          ((isOwner && !member.role.isOwner) ||
                              (isAdmin && member.role.isMember));

                      return Column(
                        children: [
                          const Divider(height: 16),
                          Row(
                            children: [
                              AppAvatar(
                                name: member.fullName,
                                avatarUrl: member.avatarUrl,
                                size: 36,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${member.fullName}${isSelf ? ' (You)' : ''}',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            AppColors.textPrimaryOf(context),
                                      ),
                                    ),
                                    Text(
                                      member.role.dbValue,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textMutedOf(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (canChangeRole)
                                PopupMenuButton<String>(
                                  tooltip: 'Manage member',
                                  enabled: !membersAction.isLoading,
                                  onSelected: (action) {
                                    if (action == 'MAKE_ADMIN') {
                                      _changeRole(
                                        context,
                                        ref,
                                        member,
                                        FlatRole.admin,
                                      );
                                    } else if (action == 'MAKE_MEMBER') {
                                      _changeRole(
                                        context,
                                        ref,
                                        member,
                                        FlatRole.member,
                                      );
                                    } else if (action == 'TRANSFER_OWNER') {
                                      _confirmTransferOwnership(
                                        context,
                                        ref,
                                        member,
                                      );
                                    } else if (action == 'REMOVE') {
                                      _confirmRemoveMember(
                                        context,
                                        ref,
                                        member,
                                      );
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    if (member.role != FlatRole.admin)
                                      const PopupMenuItem(
                                        value: 'MAKE_ADMIN',
                                        child: Text('Promote to Admin'),
                                      ),
                                    if (member.role == FlatRole.admin)
                                      const PopupMenuItem(
                                        value: 'MAKE_MEMBER',
                                        child: Text('Change Role to Member'),
                                      ),
                                    const PopupMenuItem(
                                      value: 'TRANSFER_OWNER',
                                      child: Text('Transfer Ownership'),
                                    ),
                                    if (canRemove)
                                      const PopupMenuItem(
                                        value: 'REMOVE',
                                        child: Text(
                                          'Remove Member',
                                          style:
                                              TextStyle(color: AppColors.error),
                                        ),
                                      ),
                                  ],
                                )
                              else if (canRemove)
                                IconButton(
                                  tooltip: 'Remove Member',
                                  icon: const Icon(
                                    Icons.person_remove_outlined,
                                    color: AppColors.error,
                                    size: 20,
                                  ),
                                  onPressed: membersAction.isLoading
                                      ? null
                                      : () => _confirmRemoveMember(
                                            context,
                                            ref,
                                            member,
                                          ),
                                ),
                            ],
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Danger Zone
              AppCard(
                color: AppColors.errorSurface,
                borderColor: AppColors.errorBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Danger Zone',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.errorDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leaving a flat revokes future access while preserving historical financial records.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.errorDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    AppButton(
                      label: 'Leave Flat',
                      icon: Icons.exit_to_app,
                      variant: AppButtonVariant.destructive,
                      isLoading: membersAction.isLoading,
                      onPressed: currentMember == null
                          ? null
                          : () {
                              if (isOwner && ownerCount <= 1) {
                                _showOwnerLeaveBlockedDialog(
                                  context,
                                  ref,
                                  activeMembers
                                      .where((m) => !m.role.isOwner)
                                      .toList(),
                                );
                              } else {
                                _confirmLeaveFlat(context, ref);
                              }
                            },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _changeRole(
    BuildContext context,
    WidgetRef ref,
    FlatMember member,
    FlatRole newRole,
  ) async {
    final ok = await ref.read(membersControllerProvider.notifier).changeRole(
          flatId: flatId,
          memberId: member.id,
          newRole: newRole,
        );
    if (!context.mounted) return;
    final err = ref.read(membersControllerProvider).failure;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${member.fullName} is now ${newRole.dbValue}.'
              : (err?.userMessage ?? 'Unable to update role.'),
        ),
      ),
    );
  }

  Future<void> _confirmTransferOwnership(
    BuildContext context,
    WidgetRef ref,
    FlatMember target,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Transfer Ownership'),
        content: Text(
          'Transfer flat ownership to ${target.fullName}? You will become an ADMIN. This action cannot be undone without the new owner transferring it back.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Transfer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok = await ref
        .read(membersControllerProvider.notifier)
        .transferOwnership(flatId: flatId, targetMemberId: target.id);
    if (!context.mounted) return;
    final err = ref.read(membersControllerProvider).failure;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Ownership transferred to ${target.fullName}.'
              : (err?.userMessage ?? 'Unable to transfer ownership.'),
        ),
      ),
    );
  }

  Future<void> _confirmRemoveMember(
    BuildContext context,
    WidgetRef ref,
    FlatMember member,
  ) async {
    final reasonCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Remove ${member.fullName}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This action cannot be undone. Financial history will remain preserved.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
                hintText: 'e.g., Moved out of the flat',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Remove Member'),
          ),
        ],
      ),
    );
    final reason = reasonCtrl.text.trim();
    Future<void>.delayed(const Duration(milliseconds: 300), reasonCtrl.dispose);

    if (confirmed != true || !context.mounted) return;
    final ok = await ref
        .read(membersControllerProvider.notifier)
        .removeMember(
          flatId: flatId,
          memberId: member.id,
          reason: reason.isEmpty ? null : reason,
        );
    if (!context.mounted) return;
    final err = ref.read(membersControllerProvider).failure;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${member.fullName} removed from flat.'
              : (err?.userMessage ?? 'Unable to remove member.'),
        ),
      ),
    );
  }

  Future<void> _showOwnerLeaveBlockedDialog(
    BuildContext context,
    WidgetRef ref,
    List<FlatMember> candidates,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Ownership Transfer Required'),
        content: Text(
          candidates.isEmpty
              ? 'You are the only active member and owner of this flat. Add another member and transfer ownership before leaving.'
              : 'You are the sole owner of this flat. Transfer ownership to another member before leaving.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('OK'),
          ),
          if (candidates.isNotEmpty)
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                _confirmTransferOwnership(context, ref, candidates.first);
              },
              child: Text('Transfer to ${candidates.first.fullName}'),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmLeaveFlat(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Leave Flat?'),
        content: const Text(
          'This action cannot be undone. Financial history will remain preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Leave Flat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final ok =
        await ref.read(membersControllerProvider.notifier).leaveFlat(flatId);
    if (!context.mounted) return;
    if (ok) {
      context.go('/');
    } else {
      final err = ref.read(membersControllerProvider).failure;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err?.userMessage ?? 'Unable to leave flat.'),
        ),
      );
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMutedOf(context),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
