import 'package:flutter/material.dart';

/// Authoritative FlatMaates color tokens matching the visual specification.
///
/// Financial convention (preserved across the entire app):
/// - Credit / money received / positive balance -> GREEN ([success])
/// - Debit / money owed / negative balance -> RED ([error])
final class AppColors {
  const AppColors._();

  // Brand / Primary (Deep Navy-Purple)
  static const Color primary = Color(0xFF1B194B);
  static const Color primaryDark = Color(0xFF13113A);
  static const Color primaryLight = Color(0xFF2E2B66);
  static const Color primarySubtle = Color(0xFFEEF2FF);

  // Accent / Links (Indigo)
  static const Color accent = Color(0xFF4F46E5);
  static const Color info = Color(0xFF4F46E5);
  static const Color infoSurface = Color(0xFFEEF2FF);

  // Backgrounds & Surfaces (Light Mode)
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFF1F5F9);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);

  // Semantic Status Colors
  static const Color success = Color(0xFF0E8A4C);
  static const Color successDark = Color(0xFF15803D);
  static const Color successSurface = Color(0xFFE8F7EF);
  static const Color successBorder = Color(0xFFBBF7D0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFB45309);
  static const Color warningSurface = Color(0xFFFEFCE8);
  static const Color warningBorder = Color(0xFFFDE68A);
  static const Color warningIconBg = Color(0xFFFEF3C7);

  static const Color error = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFB91C1C);
  static const Color errorSurface = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);

  static const Color neutral = Color(0xFF64748B);
  static const Color neutralSurface = Color(0xFFF1F5F9);

  // Category / Chart colors
  static const Color chartInactiveBar = Color(0xFFCBD5E1);
  static const Color chartActiveBar = Color(0xFF1B194B);
  static const Color badgeRed = Color(0xFFEF4444);

  // Dark Mode Surface Tokens (secondary support)
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF131C31);
  static const Color darkSurfaceVariant = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF283548);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFCBD5E1);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgOf(BuildContext context) =>
      isDark(context) ? darkBackground : background;

  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? darkSurface : surface;

  static Color surfaceVariantOf(BuildContext context) =>
      isDark(context) ? darkSurfaceVariant : surfaceVariant;

  static Color borderOf(BuildContext context) =>
      isDark(context) ? darkBorder : border;

  static Color textPrimaryOf(BuildContext context) =>
      isDark(context) ? darkTextPrimary : textPrimary;

  static Color textSecondaryOf(BuildContext context) =>
      isDark(context) ? darkTextSecondary : textSecondary;

  static Color textMutedOf(BuildContext context) =>
      isDark(context) ? darkTextMuted : textMuted;
}
