import 'model/scheduled_payment.dart';

abstract interface class ScheduledPaymentRepository {
  Stream<List<ScheduledPayment>> watchAll({String? accountId});

  Future<void> upsert(ScheduledPayment payment);
}
