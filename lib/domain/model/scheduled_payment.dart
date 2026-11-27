import '../money.dart';
import '../recurrence/recurrence.dart';

enum ScheduledPaymentKind { bill, income, transfer, subscription }

/// A recurring (or one-off future) payment; [amount] is signed.
class ScheduledPayment {
  const ScheduledPayment({
    required this.id,
    required this.accountId,
    required this.amount,
    this.categoryId,
    required this.label,
    required this.kind,
    required this.recurrence,
    this.toAccountId,
  });

  final String id;
  final String accountId;
  final Money amount;
  final String? categoryId;
  final String label;
  final ScheduledPaymentKind kind;
  final Recurrence recurrence;
  final String? toAccountId;
}
