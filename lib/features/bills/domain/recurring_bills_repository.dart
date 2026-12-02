import '../../../core/result/result.dart';
import '../../../core/utils/money.dart';
import 'recurring_bill_models.dart';

/// Repository contract for managing recurring household bill configurations.
abstract interface class RecurringBillsRepository {
  Future<Result<List<RecurringBill>>> getFlatBills(String flatId);

  Future<Result<RecurringBill>> createBill({
    required String flatId,
    required String name,
    required BillCategory category,
    required Money expectedAmount,
    BillFrequency frequency = BillFrequency.monthly,
    required int dueDay,
    int reminderDaysBefore = 3,
  });

  Future<Result<RecurringBill>> updateBill({
    required String billId,
    String? name,
    BillCategory? category,
    Money? expectedAmount,
    BillFrequency? frequency,
    int? dueDay,
    int? reminderDaysBefore,
    bool? active,
  });

  Future<Result<RecurringBill>> setBillActive({
    required String billId,
    required bool active,
  });
}
