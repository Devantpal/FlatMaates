import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Compact circular member avatar using profile photo if available,
/// or clean initials fallback (never inventing fake photos).
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 36,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String name;
  final String? avatarUrl;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'F';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? AppColors.surfaceVariantOf(context);
    final fg = foregroundColor ?? AppColors.textPrimaryOf(context);

    if (avatarUrl != null && avatarUrl!.trim().isNotEmpty) {
      return ClipOval(
        child: Image.network(
          avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _InitialsCircle(
            size: size,
            initials: _initials,
            bg: bg,
            fg: fg,
          ),
        ),
      );
    }

    return _InitialsCircle(
      size: size,
      initials: _initials,
      bg: bg,
      fg: fg,
    );
  }
}

class _InitialsCircle extends StatelessWidget {
  const _InitialsCircle({
    required this.size,
    required this.initials,
    required this.bg,
    required this.fg,
  });

  final double size;
  final String initials;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderOf(context), width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

/// Dark navy-purple monogram circle `[F]` used in the Flat TopBar and Welcome screen.
class FlatMonogramAvatar extends StatelessWidget {
  const FlatMonogramAvatar({
    super.key,
    this.letter = 'F',
    this.size = 36,
    this.borderRadius,
  });

  final String letter;
  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: borderRadius != null
            ? BorderRadius.circular(borderRadius!)
            : BorderRadius.circular(size / 2),
      ),
      alignment: Alignment.center,
      child: Text(
        letter.isEmpty ? 'F' : letter[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.44,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
