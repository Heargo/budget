import 'model/transaction.dart';
import 'money.dart';

abstract interface class TransactionRepository {
  /// [from] inclusive, [to] exclusive; newest first.
  Stream<List<Transaction>> watchAll({
    DateTime? from,
    DateTime? to,
    String? accountId,
  });

  /// Positive sum of negative amounts, transfers excluded.
  Stream<Money> watchExpenseTotal({
    required DateTime from,
    required DateTime to,
    String? accountId,
  });

  Future<void> add(Transaction transaction);

  /// Records two opposite transactions sharing [transferId]; [amount] is positive.
  Future<void> addTransfer({
    required String transferId,
    required String fromTransactionId,
    required String toTransactionId,
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    required DateTime date,
    required String label,
    String? scheduledPaymentId,
  });
}
