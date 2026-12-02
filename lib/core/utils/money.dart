/// Immutable monetary value represented strictly in integer minor units.
///
/// For INR, 1 Rupee = 100 paise.
/// Example: `₹100.50` is stored as `10050` paise.
///
/// Authoritative financial calculations MUST NEVER use `double`.
final class Money implements Comparable<Money> {
  const Money.fromPaise(this.paise);

  /// Creates [Money] from whole rupees and optional paise (0..99).
  factory Money.fromRupees(int rupees, {int paise = 0}) {
    if (paise < 0 || paise >= paisePerRupee) {
      throw ArgumentError.value(paise, 'paise', 'Must be between 0 and 99');
    }
    final sign = rupees < 0 ? -1 : 1;
    return Money.fromPaise(rupees * paisePerRupee + sign * paise);
  }

  /// Parses an INR string (e.g. `"1000"`, `"1,234.50"`, `"₹500.5"`) into
  /// integer paise without floating-point arithmetic, or returns `null`.
  static Money? tryParseInr(String raw) {
    final cleaned = raw.trim().replaceAll('₹', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final parts = cleaned.split('.');
    if (parts.length > 2) return null;
    final rupeeStr = parts[0].isEmpty && parts.length == 2 ? '0' : parts[0];
    final rupees = int.tryParse(rupeeStr);
    if (rupees == null) return null;
    var paise = 0;
    if (parts.length == 2 && parts[1].isNotEmpty) {
      if (parts[1].length > 2) return null;
      final parsedPaise = int.tryParse(parts[1].padRight(2, '0'));
      if (parsedPaise == null || parsedPaise < 0) return null;
      paise = parsedPaise;
    }
    return Money.fromRupees(rupees, paise: paise);
  }

  static const int paisePerRupee = 100;
  static const Money zero = Money.fromPaise(0);

  /// Total amount in integer paise.
  final int paise;

  bool get isZero => paise == 0;
  bool get isPositive => paise > 0;
  bool get isNegative => paise < 0;

  Money operator +(Money other) => Money.fromPaise(paise + other.paise);
  Money operator -(Money other) => Money.fromPaise(paise - other.paise);
  Money operator -() => Money.fromPaise(-paise);

  Money abs() => Money.fromPaise(paise.abs());

  /// Formats the amount in INR (e.g. `₹100.50` or `-₹100.50`).
  String formatInr() {
    final prefix = isNegative ? '-₹' : '₹';
    final absolutePaise = paise.abs();
    final rupees = absolutePaise ~/ paisePerRupee;
    final remPaise = (absolutePaise % paisePerRupee).toString().padLeft(2, '0');
    return '$prefix$rupees.$remPaise';
  }

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => 'Money(paise: $paise)';
}
