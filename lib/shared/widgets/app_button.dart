import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';

enum AppButtonVariant {
  primary,
  secondary,
  success,
  destructive,
}

/// Standardized button matching the reference UI's compact, moderate-radius buttons.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.expanded = true,
    this.height = 44,
    this.padding,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool expanded;
  final double height;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null || isLoading;

    Color bg;
    Color fg;
    BorderSide? border;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = AppColors.primary;
        fg = Colors.white;
        border = null;
      case AppButtonVariant.secondary:
        bg = AppColors.surfaceOf(context);
        fg = AppColors.textPrimaryOf(context);
        border = BorderSide(color: AppColors.borderOf(context), width: 1);
      case AppButtonVariant.success:
        bg = AppColors.success;
        fg = Colors.white;
        border = null;
      case AppButtonVariant.destructive:
        bg = AppColors.surfaceOf(context);
        fg = AppColors.error;
        border = const BorderSide(color: AppColors.errorBorder, width: 1);
    }

    final child = isLoading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 7),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.button.copyWith(color: fg),
                ),
              ),
            ],
          );

    final button = SizedBox(
      height: height,
      width: expanded ? double.infinity : null,
      child: Material(
        color: isDisabled ? bg.withValues(alpha: 0.55) : bg,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.button,
          side: border ?? BorderSide.none,
        ),
        child: InkWell(
          onTap: isDisabled ? null : onPressed,
          borderRadius: AppRadius.button,
          child: Padding(
            padding: padding ?? const EdgeInsets.symmetric(horizontal: 14),
            child: Center(child: child),
          ),
        ),
      ),
    );

    return button;
  }
}
