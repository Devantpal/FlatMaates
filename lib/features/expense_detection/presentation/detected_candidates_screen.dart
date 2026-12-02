import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/build_variant.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../../shared/widgets/app_status_chip.dart';
import '../domain/detected_notification_candidate.dart';
import '../domain/payment_notification_parser.dart';
import '../providers/expense_detection_providers.dart';

/// Reference Page 8: Expense Inbox / Automatic Expense Detection screen.
class DetectedCandidatesScreen extends ConsumerStatefulWidget {
  const DetectedCandidatesScreen({
    this.flatId,
    super.key,
  });

  final String? flatId;

  @override
  ConsumerState<DetectedCandidatesScreen> createState() =>
      _DetectedCandidatesScreenState();
}

class _DetectedCandidatesScreenState
    extends ConsumerState<DetectedCandidatesScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    ref.invalidate(notificationAccessStatusProvider);
    ref.invalidate(detectionEnabledProvider);
    ref.invalidate(detectedCandidatesProvider);
  }

  String _formatRelativeTime(DateTime utcTime) {
    final diff = DateTime.now().toUtc().difference(utcTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return 'Detected ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Detected ${diff.inHours}h ago';
    return AppFormatters.isoDate(utcTime);
  }

  Future<void> _openReviewSheet(
    DetectedNotificationCandidate candidate,
    ParsedPaymentDetails parsed,
  ) async {
    final controller = ref.read(expenseDetectionControllerProvider.notifier);
    if (candidate.status.isDetected) {
      await controller.markReviewed(candidate.id);
    }
    if (!mounted) return;

    final amountCtrl = TextEditingController(
      text: parsed.formattedInputAmount ?? '',
    );
    final entityCtrl = TextEditingController(
      text: parsed.merchantOrPayee ??
          (candidate.title.isNotEmpty
              ? candidate.title
              : parsed.sourceAppName),
    );
    final descCtrl = TextEditingController(
      text: [
        'Paid via ${parsed.sourceAppName}',
        if (parsed.transactionRef != null) 'UPI Ref: ${parsed.transactionRef}',
      ].join(' · '),
    );
    var selectedDate = candidate.postedAt.toLocal();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            final entityLabel = switch (parsed.direction) {
              PaymentDirection.incoming => 'Received from',
              PaymentDirection.outgoing => 'Paid to',
              PaymentDirection.unknown => 'Merchant / Person',
            };

            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Review Payment',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimaryOf(sheetCtx),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Chip(label: Text(parsed.sourceAppName)),
                        Chip(label: Text(parsed.direction.label)),
                        if (parsed.transactionRef != null)
                          Chip(label: Text('UPI Ref: ${parsed.transactionRef}')),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Amount (₹)',
                        prefixText: '₹ ',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: entityCtrl,
                      decoration: InputDecoration(
                        labelText: entityLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: sheetCtx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setSheetState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Transaction Date',
                          suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        ),
                        child: Text(AppFormatters.isoDate(selectedDate)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Personal Transaction',
                            variant: AppButtonVariant.secondary,
                            onPressed: widget.flatId == null
                                ? null
                                : () {
                                    final parsedAmount = Money.tryParseInr(
                                      amountCtrl.text.trim(),
                                    );
                                    Navigator.pop(sheetCtx);
                                    context.push(
                                      '/flats/${widget.flatId}/personal-ledger/new',
                                      extra: {
                                        'initialTitle': entityCtrl.text.trim(),
                                        'initialAmountPaise':
                                            parsedAmount?.paise ??
                                                parsed.amountPaise,
                                        'initialNotes': descCtrl.text.trim(),
                                        'initialDate': selectedDate,
                                        'initialEntryType':
                                            parsed.direction ==
                                                    PaymentDirection.incoming
                                                ? 'I Borrowed'
                                                : 'I Lent',
                                        'detectedCandidateId': candidate.id,
                                      },
                                    );
                                  },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            label: 'Approve as Shared',
                            onPressed: widget.flatId == null
                                ? null
                                : () {
                                    final parsedAmount = Money.tryParseInr(
                                      amountCtrl.text.trim(),
                                    );
                                    Navigator.pop(sheetCtx);
                                    context.push(
                                      '/flats/${widget.flatId}/expenses/new',
                                      extra: {
                                        'initialTitle': entityCtrl.text.trim(),
                                        'initialAmountPaise':
                                            parsedAmount?.paise ??
                                                parsed.amountPaise,
                                        'initialNotes': descCtrl.text.trim(),
                                        'initialDate': selectedDate,
                                        'detectedCandidateId': candidate.id,
                                      },
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    amountCtrl.dispose();
    entityCtrl.dispose();
    descCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final capability = ref.watch(detectionCapabilityProvider);
    if (!capability.isNotificationListenerAvailable) {
      return AppScaffold(
        flatId: widget.flatId,
        title: 'Detected Payments',
        showBack: true,
        currentTab: AppNavTab.hub,
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.primary),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Payment detection is unavailable in this Test build.',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    'The production FlatMaates app uses Android Notification Listener to detect supported payment notifications locally on the device.',
                    style: TextStyle(fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final accessAsync = ref.watch(notificationAccessStatusProvider);
    final candidatesAsync = ref.watch(detectedCandidatesProvider);
    final controller = ref.read(expenseDetectionControllerProvider.notifier);

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Detected Payments',
      showBack: true,
      showBottomNav: widget.flatId != null,
      currentTab: AppNavTab.hub,
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageHorizontal,
            14,
            AppSpacing.pageHorizontal,
            24,
          ),
          children: [
            _NotificationAccessBanner(
              accessAsync: accessAsync,
              onOpenSettings: () => controller.openSystemSettings(),
              onOpenDetectionSettings: () =>
                  context.push('/detection/settings'),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: 10),
              AppButton(
                label: 'Debug: Inject Synthetic UPI Candidate',
                icon: Icons.bug_report_outlined,
                variant: AppButtonVariant.secondary,
                height: 38,
                onPressed: () async {
                  final now = DateTime.now().toUtc();
                  final ms = now.millisecondsSinceEpoch;
                  final candidate = DetectedNotificationCandidate(
                    id: 'debug-$ms',
                    packageName: 'com.google.android.apps.nbu.paisa.user',
                    notificationKey: 'debug-key-$ms',
                    title: 'Debug Merchant',
                    text: 'Paid ₹10 to Debug Merchant via UPI Ref No 900000000001',
                    dedupHash: DetectedNotificationCandidate.computeDedupHash(
                      packageName: 'com.google.android.apps.nbu.paisa.user',
                      notificationKey: 'debug-key-$ms',
                      postedAtMs: ms,
                    ),
                    postedAt: now,
                    receivedAt: now,
                    status: DetectedCandidateStatus.detected,
                  );
                  await ref
                      .read(detectedCandidatesRepositoryProvider)
                      .insertCandidate(candidate);
                  await _refreshAll();
                },
              ),
            ],
            const SizedBox(height: 14),
            candidatesAsync.when(
              loading: () => const AppLoadingState(itemCount: 3),
              error: (err, _) => AppErrorState(
                message: 'Unable to load detected expenses.',
                onRetry: _refreshAll,
              ),
              data: (items) {
                final seenFingerprints = <String>{};
                final normalized =
                    <({DetectedNotificationCandidate candidate, ParsedPaymentDetails parsed})>[];
                for (final c in items) {
                  final parsed = PaymentNotificationParser.parse(c);
                  if (!parsed.isDisplayableCandidate) continue;
                  final fp = parsed.logicalFingerprint(c.postedAt);
                  if (seenFingerprints.add(fp)) {
                    normalized.add((candidate: c, parsed: parsed));
                  }
                }

                if (normalized.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'No pending detections',
                    subtitle:
                        'Incoming UPI and bank payment alerts will appear here for review. Nothing is posted until you approve.',
                    actionLabel: 'Detection Settings',
                    onAction: () => context.push('/detection/settings'),
                  );
                }

                return Column(
                  children: normalized.map((entry) {
                    final c = entry.candidate;
                    final parsed = entry.parsed;
                    final amountLabel = parsed.amountPaise != null
                        ? Money.fromPaise(parsed.amountPaise!).formatInr()
                        : 'Amount could not be verified';
                    final sourceLabel = parsed.effectiveSourceLabel;
                    final directionTitle = switch (parsed.direction) {
                      PaymentDirection.outgoing =>
                        parsed.merchantOrPayee != null
                            ? '$sourceLabel → ${parsed.merchantOrPayee}'
                            : '$sourceLabel · Debit',
                      PaymentDirection.incoming =>
                        parsed.merchantOrPayee != null
                            ? '${parsed.merchantOrPayee} → $sourceLabel'
                            : '$sourceLabel · ${parsed.isRefund ? 'Refund Credit' : 'Credit'}',
                      PaymentDirection.unknown =>
                        parsed.merchantOrPayee ?? '$sourceLabel · Review details',
                    };
                    final statusKind = switch (c.status) {
                      DetectedCandidateStatus.approved => AppStatusKind.approved,
                      DetectedCandidateStatus.ignored => AppStatusKind.rejected,
                      DetectedCandidateStatus.reviewed => AppStatusKind.partial,
                      DetectedCandidateStatus.detected => AppStatusKind.pending,
                    };
                    final canAct = !c.status.isApproved && !c.status.isIgnored;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        amountLabel,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: parsed.direction ==
                                                  PaymentDirection.incoming
                                              ? AppColors.success
                                              : AppColors.textPrimaryOf(
                                                  context),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        directionTitle,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color:
                                              AppColors.textPrimaryOf(context),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${parsed.direction.label}${parsed.isRefund ? ' · Refund' : ''} · Confidence: ${parsed.confidenceLabel} · ${_formatRelativeTime(c.postedAt)}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textMutedOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                AppStatusText(
                                  label: c.status.dbValue,
                                  kind: statusKind,
                                ),
                              ],
                            ),
                            if (parsed.transactionRef != null) ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariantOf(context),
                                  borderRadius: AppRadius.input,
                                  border: Border.all(
                                    color: AppColors.borderOf(context),
                                  ),
                                ),
                                child: Text(
                                  'UPI Ref: ${parsed.transactionRef}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondaryOf(context),
                                  ),
                                ),
                              ),
                            ],
                            if (canAct) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      label: 'Ignore',
                                      icon: Icons.close,
                                      variant: AppButtonVariant.secondary,
                                      height: 38,
                                      onPressed: () =>
                                          controller.markIgnored(c.id),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: AppButton(
                                      label: 'Review',
                                      icon: Icons.rate_review_outlined,
                                      height: 38,
                                      onPressed: () =>
                                          _openReviewSheet(c, parsed),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationAccessBanner extends StatelessWidget {
  const _NotificationAccessBanner({
    required this.accessAsync,
    required this.onOpenSettings,
    required this.onOpenDetectionSettings,
  });

  final AsyncValue<NotificationAccessStatus> accessAsync;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenDetectionSettings;

  @override
  Widget build(BuildContext context) {
    final status = accessAsync.value;
    if (status == NotificationAccessStatus.disabled) {
      return AppCard(
        color: AppColors.warningSurface,
        borderColor: AppColors.warningBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  size: 18,
                  color: AppColors.warning,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Notification Access Disabled',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.warningDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Notification content is processed locally on this device. Raw notification content is not uploaded to the FlatMaates server. Detection can be disabled from Settings.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.warningDark,
              ),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Enable Notification Access',
              height: 36,
              onPressed: onOpenSettings,
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Row(
        children: [
          Icon(
            status == NotificationAccessStatus.enabled
                ? Icons.verified_user_outlined
                : Icons.info_outline,
            size: 18,
            color: status == NotificationAccessStatus.enabled
                ? AppColors.success
                : AppColors.info,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status == NotificationAccessStatus.enabled
                      ? 'Local UPI & Bank Detection Active'
                      : 'Local Payment Detection',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimaryOf(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Processed locally on this device. Raw content is never uploaded.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onOpenDetectionSettings,
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }
}
