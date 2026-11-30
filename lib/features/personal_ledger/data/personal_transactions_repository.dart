import '../../../core/result/result.dart';
import '../domain/personal_balance.dart';
import '../domain/personal_transaction.dart';

abstract interface class PersonalTransactionsRepository {
  Future<Result<List<PersonalTransaction>>> getTransactions(String flatId);

  Future<Result<List<PersonalBalance>>> getPersonalBalances(String flatId);

  Future<Result<PersonalTransaction>> createTransaction({
    required String flatId,
    required String fromMemberId,
    required String toMemberId,
    required int amountPaise,
    String? description,
    DateTime? occurredAt,
  });

  Future<Result<PersonalTransaction>> cancelTransaction(String transactionId);
}
