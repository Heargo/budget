import '../model/scheduled_payment.dart';
import '../model/transaction.dart';
import '../reconciliation/reconciliation.dart';
import '../recurrence/recurrence.dart';

/// Days around an occurrence within which an operation is that occurrence.
const _dateToleranceDays = 3;

/// Cents by which an operation may differ from the payment amount.
const _amountToleranceCents = 100;

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

bool _closeLabels(String a, String b) {
  final x = normalizeLabel(a);
  final y = normalizeLabel(b);
  if (x.isEmpty || y.isEmpty) return false;
  return x == y || x.contains(y) || y.contains(x);
}

/// Candidate occurrences of [r] around [d], extended backwards before its
/// start (except for a payment limited by a count, which is not extended).
Iterable<DateTime> _occurrencesNear(Recurrence r, DateTime d) sync* {
  final int k;
  switch (r.interval.unit) {
    case IntervalUnit.day:
    case IntervalUnit.week:
      final step =
          r.interval.n * (r.interval.unit == IntervalUnit.week ? 7 : 1);
      k = _day(d).difference(_day(r.start)).inDays ~/ step;
    case IntervalUnit.month:
      final months =
          (d.year * 12 + d.month) - (r.start.year * 12 + r.start.month);
      k = months ~/ r.interval.n;
  }
  for (var i = k - 2; i <= k + 2; i++) {
    if (i < 0) {
      if (r.end is CountEnd) continue;
      yield _day(r.extendedOccurrence(i));
    } else {
      final o = r.occurrence(i);
      if (o != null) yield _day(o);
    }
  }
}

/// Whether the expense [t] is an occurrence of one of [scheduled]: it carries
/// the id of a payment, or sits on the same account at the same amount (to
/// 1 EUR), within 3 days of an occurrence of the payment's recurrence (also
/// extended backwards), with a close label or the same category.
bool isScheduledOccurrence(Transaction t, List<ScheduledPayment> scheduled) {
  if (t.scheduledPaymentId != null) return true;
  final date = _day(t.date);
  for (final p in scheduled) {
    if (p.kind == ScheduledPaymentKind.income ||
        p.kind == ScheduledPaymentKind.transfer) {
      continue;
    }
    if (p.accountId != t.accountId) continue;
    if ((p.amount.cents - t.amount.cents).abs() > _amountToleranceCents) {
      continue;
    }
    final sameCategory = p.categoryId != null && p.categoryId == t.categoryId;
    if (!sameCategory && !_closeLabels(p.label, t.label)) continue;
    for (final o in _occurrencesNear(p.recurrence, date)) {
      if (o.difference(date).inDays.abs() <= _dateToleranceDays) return true;
    }
  }
  return false;
}
