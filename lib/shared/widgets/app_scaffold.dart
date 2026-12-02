import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../features/flat_dashboard/presentation/flat_dashboard_providers.dart';
import 'app_bottom_nav.dart';
import 'app_top_bar.dart';

/// Unified application scaffold providing the reference TopBar + BottomNav shell.
class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.flatId,
    this.title,
    this.showBack = false,
    this.currentTab,
    this.showBottomNav = true,
    this.flatName,
    this.userName,
    this.onBack,
  });

  final Widget body;
  final String? flatId;
  final String? title;
  final bool showBack;
  final AppNavTab? currentTab;
  final bool showBottomNav;
  final String? flatName;
  final String? userName;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fid = flatId;
    final pendingApprovals = fid != null
        ? (ref.watch(flatDashboardProvider(fid)).value?.pendingApprovalsCount ??
            0)
        : 0;

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: AppTopBar(
        flatId: fid,
        title: title,
        showBack: showBack,
        flatName: flatName,
        userName: userName,
        onBack: onBack,
      ),
      body: body,
      bottomNavigationBar: showBottomNav && fid != null
          ? AppBottomNav(
              currentTab: currentTab,
              flatId: fid,
              pendingSharedCount: pendingApprovals,
            )
          : null,
    );
  }
}
