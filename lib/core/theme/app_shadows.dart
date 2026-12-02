import 'package:flutter/material.dart';

/// Restrained elevation shadows matching the clean financial-dashboard style.
final class AppShadows {
  const AppShadows._();

  static const List<BoxShadow> none = [];

  static final List<BoxShadow> card = [
    BoxShadow(
      color: const Color(0xFF0F172A).withValues(alpha: 0.03),
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  static final List<BoxShadow> heroCard = [
    BoxShadow(
      color: const Color(0xFF1B194B).withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static final List<BoxShadow> fab = [
    BoxShadow(
      color: const Color(0xFF1B194B).withValues(alpha: 0.28),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
}
