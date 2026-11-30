import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

enum LedgerEntryType {
  credit('CREDIT'),
  debit('DEBIT');

  const LedgerEntryType(this.dbValue);
  final String dbValue;

  static Result<LedgerEntryType> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final t in LedgerEntryType.values) {
      if (t.dbValue == normalized) return Success<LedgerEntryType>(t);
    }
    return Failure<LedgerEntryType>(
      ValidationError(
        userMessage: 'Invalid ledger entry type.',
        developerMessage: 'Unrecognized LedgerEntryType: $raw',
      ),
    );
  }
}

/// Immutable two-sided ledger entry (`CREDIT` = owed to payer; `DEBIT` = owed by participant).
final class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.flatId,
    required this.expenseId,
    required this.memberId,
    required this.entryType,
    required this.amountPaise,
    this.sourceSplitId,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String flatId;
  final String expenseId;
  final String memberId;
  final LedgerEntryType entryType;
  final int amountPaise;
  final String? sourceSplitId;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Signed contribution in paise (`+amountPaise` for CREDIT, `-amountPaise` for DEBIT).
  int get signedPaise =>
      entryType == LedgerEntryType.credit ? amountPaise : -amountPaise;
}
