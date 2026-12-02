import 'package:flutter/material.dart';

/// Consistent border radius tokens across cards, buttons, chips, and sheets.
final class AppRadius {
  const AppRadius._();

  static const double xs = 8.0;
  static const double sm = 10.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double pill = 999.0;

  static final BorderRadius card = BorderRadius.circular(lg);
  static final BorderRadius button = BorderRadius.circular(md);
  static final BorderRadius input = BorderRadius.circular(md);
  static final BorderRadius chip = BorderRadius.circular(pill);
  static final BorderRadius sheet = const BorderRadius.vertical(
    top: Radius.circular(24),
  );
}
