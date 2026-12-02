import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';

/// Reference Pages 17 & 18: Welcome & 3-Step Onboarding Walkthrough.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = -1; // -1 = Welcome screen (Page 17), 0..2 = Feature slides (Page 18)

  static const _slides = [
    (
      counter: '01 / 03',
      title: 'Shared Flat Ledger Without Guesswork',
      body:
          'Split groceries, rent, and electricity fairly among only the flatmates involved — never charging absent members unfairly.',
      footer: 'Equal · Custom · Percentage · Selected',
    ),
    (
      counter: '02 / 03',
      title: 'Quorum Approvals & Dispute Protection',
      body:
          'Every expense draft can be reviewed, approved, or disputed by flatmates before posting to the immutable shared ledger.',
      footer: 'Audit Trail · Majority Quorum · RLS Isolation',
    ),
    (
      counter: '03 / 03',
      title: 'Isolated Personal Loans & UPI Settlements',
      body:
          'Track member-to-member loans separately from flat bills, verify UPI transfers, and export monthly PDF/WhatsApp statements.',
      footer: 'Personal Ledger · UPI Proof · Monthly Closing',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.bgOf(context),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            border: Border(
              bottom: BorderSide(color: AppColors.borderOf(context)),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Flatmates',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_outlined
                          : Icons.nightlight_round_outlined,
                      size: 20,
                    ),
                    color: AppColors.textSecondaryOf(context),
                    onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: _step < 0 ? _buildWelcome(context) : _buildSlide(context),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FlatMonogramAvatar(letter: 'F', size: 68, borderRadius: 20),
            const SizedBox(height: 18),
            Text(
              'Flatmates',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Live Together. Split Smarter. Stay Balanced.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Shared apartment expenses, approval workflows, recurring utilities, and an isolated personal ledger.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMutedOf(context),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            AppButton(
              label: 'Get Started →',
              height: 46,
              onPressed: () => setState(() => _step = 0),
            ),
            const SizedBox(height: 10),
            AppButton(
              label: 'Open App Home',
              variant: AppButtonVariant.secondary,
              height: 46,
              onPressed: () => context.go(AppRoutes.home),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide(BuildContext context) {
    final slide = _slides[_step];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageHorizontal,
        16,
        AppSpacing.pageHorizontal,
        24,
      ),
      child: Column(
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  slide.counter,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  slide.title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimaryOf(context),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  slide.body,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondaryOf(context),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                const Divider(height: 1),
                const SizedBox(height: 12),
                Text(
                  slide.footer,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMutedOf(context),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_slides.length, (i) {
              final active = i == _step;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: active ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.borderOf(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Sign In',
                  variant: AppButtonVariant.secondary,
                  height: 46,
                  onPressed: () => context.go(AppRoutes.login),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: _step < _slides.length - 1 ? 'Next' : 'Continue',
                  height: 46,
                  onPressed: () {
                    if (_step < _slides.length - 1) {
                      setState(() => _step++);
                    } else {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
