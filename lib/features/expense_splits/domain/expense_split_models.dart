import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';

/// Immutable persisted split allocation row for an Official Expense.
final class ExpenseSplit {
  const ExpenseSplit({
    required this.id,
    required this.expenseId,
    required this.flatId,
    required this.memberId,
    required this.amount,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String expenseId;
  final String flatId;
  final String memberId;
  final Money amount;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// Input item for atomic split creation.
final class ExpenseSplitAllocation {
  const ExpenseSplitAllocation({
    required this.memberId,
    required this.amount,
  });

  final String memberId;
  final Money amount;

  Map<String, dynamic> toRpcJson() => {
        'member_id': memberId,
        'amount_paise': amount.paise,
      };
}

final class ExpenseSplitValidators {
  const ExpenseSplitValidators._();

  /// Validates non-empty allocations, positive paise, unique members, and exact sum == [expectedTotal].
  static Result<void> validateAllocations({
    required Money expectedTotal,
    required List<ExpenseSplitAllocation> allocations,
  }) {
    if (!expectedTotal.isPositive) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Expense total must be greater than zero.',
          developerMessage: 'expectedTotal must be > 0 paise',
        ),
      );
    }
    if (allocations.isEmpty) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'At least one member split is required.',
          developerMessage: 'allocations is empty',
        ),
      );
    }

    final seenMembers = <String>{};
    var sumPaise = 0;

    for (final item in allocations) {
      if (item.memberId.trim().isEmpty) {
        return const Failure<void>(
          ValidationError(
            userMessage: 'Each split must specify a valid member.',
            developerMessage: 'Empty memberId in split allocation',
          ),
        );
      }
      if (!seenMembers.add(item.memberId)) {
        return const Failure<void>(
          ValidationError(
            userMessage: 'Each member can appear only once in an expense split.',
            developerMessage: 'Duplicate memberId in split allocations',
          ),
        );
      }
      if (!item.amount.isPositive) {
        return const Failure<void>(
          ValidationError(
            userMessage: 'Every split amount must be greater than zero.',
            developerMessage: 'Split amount <= 0 paise',
          ),
        );
      }
      sumPaise += item.amount.paise;
    }

    if (sumPaise != expectedTotal.paise) {
      return Failure<void>(
        BusinessRuleError(
          userMessage:
              'Split total (${Money.fromPaise(sumPaise).formatInr()}) must equal expense total (${expectedTotal.formatInr()}).',
          developerMessage:
              'Split sum $sumPaise != expectedTotal ${expectedTotal.paise}',
        ),
      );
    }

    return const Success<void>(null);
  }
}
