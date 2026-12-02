import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Centralized semantic financial color tokens.
///
/// Product contract:
/// - Debit = GREEN (money received, owed to user, positive incoming movement)
/// - Credit = RED (money paid, user owes, outgoing movement)
/// Always pair colors with icons and explicit text labels for accessibility.
final class FinancialColors {
  const FinancialColors._();

  static const Color debit = AppColors.success;
  static const Color debitDark = Color(0xFF4ADE80);
  static const Color debitContainerLight = AppColors.successSurface;

  static const Color credit = AppColors.error;
  static const Color creditDark = Color(0xFFF87171);
  static const Color creditContainerLight = AppColors.errorSurface;

  static const Color warning = AppColors.warning;
  static const Color warningDark = Color(0xFFFBBF24);

  static const Color neutral = AppColors.neutral;
  static const Color neutralDark = AppColors.darkTextMuted;

  static Color debitFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? debitDark : debit;

  static Color creditFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? creditDark : credit;

  static Color warningFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? warningDark : warning;

  static Color neutralFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? neutralDark : neutral;
}
