import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'bill_instance_models.dart';

/// Repository contract for managing monthly bill instances.
abstract interface class BillInstancesRepository {
  Future<Result<List<BillInstance>>> getFlatBillInstances(
    String flatId, {
    DateTime? billingMonth,
  });

  Future<Result<BillInstance>> createBillInstance({
    required String flatId,
    required String recurringBillId,
    required DateTime billingMonth,
    required Money expectedAmount,
    required DateTime dueDate,
  });

  Future<Result<BillInstance>> markPaid({
    required String instanceId,
    required Money actualAmount,
    DateTime? paidAt,
  });

  /// Atomically marks a utility bill instance PAID and posts the single
  /// official equal-split expense to the shared flat ledger.
  Future<Result<void>> markPaidWithExpense({
    required String instanceId,
    required Money actualAmount,
    String? payerMemberId,
    DateTime? paidAt,
  });

  Future<Result<BillInstance>> updateStatus({
    required String instanceId,
    required BillInstanceStatus status,
  });
}
