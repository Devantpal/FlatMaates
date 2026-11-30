import 'package:flutter/material.dart';

/// Centralized branding asset paths for FlatMaates.
final class AppBrandAssets {
  const AppBrandAssets._();

  static const String logoPath = 'assets/images/flatmaates_logo.png';
}

/// Renders the official FlatMaates brand logo with consistent sizing and framing.
class FlatMaatesLogo extends StatelessWidget {
  const FlatMaatesLogo({
    super.key,
    this.size = 64,
    this.borderRadius,
  });

  final double size;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(size * 0.22);

    return ClipRRect(
      borderRadius: radius,
      child: Image.asset(
        AppBrandAssets.logoPath,
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        semanticLabel: 'FlatMaates logo',
      ),
    );
  }
}
