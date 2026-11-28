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
    this.materializedThrough,
    this.active = true,
  });

  final String id;
  final String accountId;
  final Money amount;
  final String? categoryId;
  final String label;
  final ScheduledPaymentKind kind;
  final Recurrence recurrence;
  final String? toAccountId;

  /// Last occurrence already turned into a transaction, if any.
  final DateTime? materializedThrough;

  /// A paused payment (false) is ignored by materialization and forecasts.
  final bool active;

  ScheduledPayment copyWith({DateTime? materializedThrough, bool? active}) =>
      ScheduledPayment(
        id: id,
        accountId: accountId,
        amount: amount,
        categoryId: categoryId,
        label: label,
        kind: kind,
        recurrence: recurrence,
        toAccountId: toAccountId,
        materializedThrough: materializedThrough ?? this.materializedThrough,
        active: active ?? this.active,
      );

  /// First occurrence not yet materialized; null once the recurrence is over.
  DateTime? get nextDue {
    final done = materializedThrough;
    for (var k = 0; ; k++) {
      final date = recurrence.occurrence(k);
      if (date == null) return null;
      if (done == null || date.isAfter(done)) return date;
    }
  }
}
