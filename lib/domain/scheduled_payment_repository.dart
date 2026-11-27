import 'model/scheduled_payment.dart';
import 'model/transaction.dart';

abstract interface class ScheduledPaymentRepository {
  Stream<List<ScheduledPayment>> watchAll({String? accountId});

  /// One-shot read, same order as [watchAll].
  Future<List<ScheduledPayment>> getAll({String? accountId});

  Future<void> upsert(ScheduledPayment payment);

  /// Writes [transactions] and moves the payment's `materializedThrough` to
  /// [through], all or nothing.
  Future<void> materialize(
    ScheduledPayment payment,
    List<Transaction> transactions,
    DateTime through,
  );

  /// Removes the payment only; the transactions it created stay.
  Future<void> delete(String id);
}
