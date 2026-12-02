import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../flat/presentation/flat_providers.dart';
import '../domain/app_notification.dart';
import '../providers/notifications_providers.dart';

/// Notifications screen matching the uploaded Notifications Inbox & Preferences specs.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tabIndex = 0; // 0 = Inbox, 1 = Preferences
  bool _inAppAlerts = true;
  bool _mobilePush = true;
  bool _emailStatements = true;
  bool _whatsAppAlerts = false;

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final actionState = ref.watch(notificationsControllerProvider);
    final flats = ref.watch(myFlatsProvider).value ?? const [];
    final activeFlatId = flats.isNotEmpty ? flats.first.id : null;

    return AppScaffold(
      flatId: activeFlatId,
      title: 'Notifications',
      showBack: true,
      showBottomNav: activeFlatId != null,
      currentTab: AppNavTab.home,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              14,
              AppSpacing.pageHorizontal,
              10,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariantOf(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SegmentPill(
                        label: 'Inbox ($unreadCount)',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      _SegmentPill(
                        label: 'Preferences',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (_tabIndex == 0)
                  Material(
                    color: AppColors.surfaceOf(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: AppColors.borderOf(context)),
                    ),
                    child: InkWell(
                      onTap: actionState.isSubmitting
                          ? null
                          : () => ref
                              .read(notificationsControllerProvider.notifier)
                              .markAllAsRead(),
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.done_all,
                              size: 15,
                              color: AppColors.textPrimaryOf(context),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Read All',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimaryOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _tabIndex == 1
                ? _PreferencesTab(
                    inAppAlerts: _inAppAlerts,
                    mobilePush: _mobilePush,
                    emailStatements: _emailStatements,
                    whatsAppAlerts: _whatsAppAlerts,
                    onInAppChanged: (v) => setState(() => _inAppAlerts = v),
                    onPushChanged: (v) => setState(() => _mobilePush = v),
                    onEmailChanged: (v) => setState(() => _emailStatements = v),
                    onWhatsAppChanged: (v) =>
                        setState(() => _whatsAppAlerts = v),
                  )
                : notificationsAsync.when(
                    loading: () => const AppLoadingState(itemCount: 4),
                    error: (err, _) {
                      final msg = err is AppFailure
                          ? err.userMessage
                          : 'Unable to load notifications.';
                      return AppErrorState(
                        message: msg,
                        onRetry: () => ref.invalidate(notificationsProvider),
                      );
                    },
                    data: (items) {
                      if (items.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.pageHorizontal),
                          child: AppEmptyState(
                            icon: Icons.notifications_none,
                            title: 'No notifications yet',
                            subtitle:
                                'Financial updates for your flats will appear here.',
                          ),
                        );
                      }

                      return RefreshIndicator(
                        onRefresh: () async =>
                            ref.invalidate(notificationsProvider),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.pageHorizontal,
                            4,
                            AppSpacing.pageHorizontal,
                            24,
                          ),
                          children: [
                            AppCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              child: Column(
                                children: items.indexed.map((entry) {
                                  final idx = entry.$1;
                                  final item = entry.$2;
                                  return Column(
                                    children: [
                                      if (idx > 0) const Divider(height: 1),
                                      _NotificationRow(
                                        notification: item,
                                        onTap: () => _handleTap(
                                          context,
                                          ref,
                                          item,
                                        ),
                                      ),
                                    ],
                                  );
                                }).toList(),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleTap(
    BuildContext context,
    WidgetRef ref,
    AppNotification notification,
  ) async {
    if (notification.isUnread) {
      await ref
          .read(notificationsControllerProvider.notifier)
          .markAsRead(notification.id);
    }
    if (!context.mounted) return;
    final flatId = notification.flatId;
    if (flatId == null || flatId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This item is no longer available.')),
      );
      return;
    }

    switch (notification.eventType) {
      case NotificationEventType.expenseCreated:
      case NotificationEventType.expenseApproved:
        context.push('/flats/$flatId/shared-ledger');
      case NotificationEventType.expenseApprovalRequired:
      case NotificationEventType.expenseRejected:
        context.push('/flats/$flatId/approvals');
      case NotificationEventType.settlementCreated:
      case NotificationEventType.settlementUpdated:
      case NotificationEventType.settlementCompleted:
      case NotificationEventType.settlementReminder:
        context.push('/flats/$flatId/settlements');
      case NotificationEventType.personalTransactionCreated:
      case NotificationEventType.personalRepaymentCreated:
      case NotificationEventType.personalRepaymentCancelled:
      case NotificationEventType.personalOutstandingChanged:
      case NotificationEventType.personalRepaymentReminder:
        context.push('/flats/$flatId/personal-ledger');
      case NotificationEventType.statementGenerated:
      case NotificationEventType.statementFinalized:
      case NotificationEventType.statementReadyToShare:
      case NotificationEventType.statementEmailSent:
      case NotificationEventType.statementEmailFailed:
      case NotificationEventType.monthlyStatementReady:
        context.push('/flats/$flatId/statements');
      case NotificationEventType.billDueReminder:
      case NotificationEventType.billOverdueReminder:
        context.push('/flats/$flatId/utilities');
    }
  }
}

class _SegmentPill extends StatelessWidget {
  const _SegmentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.surfaceOf(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? AppColors.textPrimaryOf(context)
                : AppColors.textMutedOf(context),
          ),
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (notification.isUnread)
                  const Text(
                    'New · ',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                Expanded(
                  child: Text(
                    notification.title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              notification.body,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondaryOf(context),
                height: 1.35,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              AppFormatters.isoDate(notification.createdAt),
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textMutedOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferencesTab extends StatelessWidget {
  const _PreferencesTab({
    required this.inAppAlerts,
    required this.mobilePush,
    required this.emailStatements,
    required this.whatsAppAlerts,
    required this.onInAppChanged,
    required this.onPushChanged,
    required this.onEmailChanged,
    required this.onWhatsAppChanged,
  });

  final bool inAppAlerts;
  final bool mobilePush;
  final bool emailStatements;
  final bool whatsAppAlerts;
  final ValueChanged<bool> onInAppChanged;
  final ValueChanged<bool> onPushChanged;
  final ValueChanged<bool> onEmailChanged;
  final ValueChanged<bool> onWhatsAppChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        4,
        AppSpacing.pageHorizontal,
        24,
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              _PrefRow(
                label: 'In-App Alerts',
                value: inAppAlerts,
                onChanged: onInAppChanged,
              ),
              const Divider(height: 1),
              _PrefRow(
                label: 'Mobile Push',
                value: mobilePush,
                onChanged: onPushChanged,
              ),
              const Divider(height: 1),
              _PrefRow(
                label: 'Email Statements',
                value: emailStatements,
                onChanged: onEmailChanged,
              ),
              const Divider(height: 1),
              _PrefRow(
                label: 'WhatsApp Alerts (Official API)',
                value: whatsAppAlerts,
                onChanged: onWhatsAppChanged,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimaryOf(context),
                ),
              ),
            ),
            SizedBox(
              width: 22,
              height: 22,
              child: Checkbox(
                value: value,
                activeColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
