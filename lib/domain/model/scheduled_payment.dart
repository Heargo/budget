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
    this.shift,
    this.personId,
  });

  final String id;
  final String accountId;
  final Money amount;
  final String? categoryId;
  final String label;
  final ScheduledPaymentKind kind;
  final Recurrence recurrence;
  final String? toAccountId;

  /// Who makes it, on a joint account; its operations carry it.
  final String? personId;

  /// Last occurrence already turned into a transaction, if any.
  final DateTime? materializedThrough;

  /// A paused payment (false) is ignored by materialization and forecasts.
  final bool active;

  /// One occurrence moved from its original date [from] to [to], if any.
  final ({DateTime from, DateTime to})? shift;

  ScheduledPayment copyWith({
    DateTime? materializedThrough,
    bool? active,
    Recurrence? recurrence,
    ({DateTime from, DateTime to})? shift,
    bool clearShift = false,
  }) => ScheduledPayment(
    id: id,
    accountId: accountId,
    amount: amount,
    categoryId: categoryId,
    label: label,
    kind: kind,
    recurrence: recurrence ?? this.recurrence,
    toAccountId: toAccountId,
    materializedThrough: materializedThrough ?? this.materializedThrough,
    active: active ?? this.active,
    shift: clearShift ? null : (shift ?? this.shift),
    personId: personId,
  );

  /// Next due date, shifted if the next occurrence was moved; null once the
  /// recurrence is over.
  DateTime? get nextDue => shift?.to ?? originalNextDue;

  /// Dates falling in [from] (inclusive) .. [to] (exclusive) that are not yet
  /// materialized, the shifted occurrence being at its new date only.
  List<DateTime> dueBetween({required DateTime from, required DateTime to}) {
    final s = shift;
    final done = materializedThrough;
    final result = <DateTime>[];
    for (var k = 0; ; k++) {
      final o = recurrence.occurrence(k);
      if (o == null) break;
      final moved = s != null && o == s.from;
      if (!o.isBefore(to) && (s == null || o.isAfter(s.from))) break;
      final d = moved ? s.to : o;
      if (done != null && !d.isAfter(done)) continue;
      if (!d.isBefore(from) && d.isBefore(to)) result.add(d);
    }
    result.sort();
    return result;
  }

  /// First occurrence not yet materialized, ignoring any shift.
  DateTime? get originalNextDue {
    final done = materializedThrough;
    for (var k = 0; ; k++) {
      final date = recurrence.occurrence(k);
      if (date == null) return null;
      if (done == null || date.isAfter(done)) return date;
    }
  }
}
