import '../../core/utils/money.dart';

/// Presentation formatting utilities matching the reference UI.
///
/// Uses integer paise arithmetic only (never floating-point for amounts).
final class AppFormatters {
  const AppFormatters._();

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats integer paise in Indian numbering system:
  /// e.g. 5384180 -> `+₹53,841.80` (if [showPlus] = true)
  /// e.g. 5209900 -> `₹52,099` (if [trimZeroPaise] = true)
  /// e.g. -1361120 -> `-₹13,611.20`
  static String inrPaise(
    int paise, {
    bool showPlus = false,
    bool trimZeroPaise = true,
  }) {
    final isNeg = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remPaise = absPaise % 100;

    final sign = isNeg
        ? '-'
        : (showPlus && paise > 0)
            ? '+'
            : '';

    final formattedRupees = _indianComma(rupees);
    if (remPaise == 0 && trimZeroPaise) {
      return '${sign}₹$formattedRupees';
    }
    final paiseStr = remPaise.toString().padLeft(2, '0');
    return '${sign}₹$formattedRupees.$paiseStr';
  }

  static String inr(
    Money money, {
    bool showPlus = false,
    bool trimZeroPaise = true,
  }) =>
      inrPaise(
        money.paise,
        showPlus: showPlus,
        trimZeroPaise: trimZeroPaise,
      );

  static String _indianComma(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return '${groups.join(',')},$last3';
  }

  /// `2026-11-29`
  static String isoDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// `01-12-2026`
  static String dmyDate(DateTime dt) {
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final y = local.year.toString().padLeft(4, '0');
    return '$d-$m-$y';
  }

  /// `Nov 2026` from `'2026-11'` or DateTime.
  static String monthLabel(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length == 2) {
      final year = parts[0];
      final m = int.tryParse(parts[1]);
      if (m != null && m >= 1 && m <= 12) {
        return '${_shortMonths[m - 1]} $year';
      }
    }
    return monthKey;
  }

  static String shortMonth(String monthKey) {
    final parts = monthKey.split('-');
    if (parts.length == 2) {
      final m = int.tryParse(parts[1]);
      if (m != null && m >= 1 && m <= 12) {
        return _shortMonths[m - 1];
      }
    }
    return monthKey;
  }
}
