import '../budget_error.dart';
import '../model/scheduled_payment.dart';
import 'recurrence.dart';

/// What a shift moves: the next occurrence only, or the whole series.
enum ShiftScope { one, series }

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Latest date a due date can be moved to: 31 Dec of next year.
DateTime shiftLatest(DateTime today) => DateTime(today.year + 1, 12, 31);

/// Earliest date a due date can be moved to: tomorrow.
DateTime shiftEarliest(DateTime today) =>
    DateTime(today.year, today.month, today.day + 1);

/// Latest date for [scope] on [p] (inclusive); null when [p] has no due date.
DateTime? shiftLatestFor(ScheduledPayment p, ShiftScope scope, DateTime today) {
  var latest = shiftLatest(today);
  final r = p.recurrence;
  if (_isOneOff(p) || scope == ShiftScope.series) {
    final e = r.end;
    if (e is UntilEnd && e.date.isBefore(latest)) latest = _day(e.date);
    return latest;
  }
  final following = _followingOriginal(p);
  if (following != null) {
    final eve = DateTime(following.year, following.month, following.day - 1);
    if (eve.isBefore(latest)) latest = eve;
  }
  return latest;
}

bool _isOneOff(ScheduledPayment p) => p.recurrence.occurrence(1) == null;

/// The original due date of the occurrence that follows the next one.
DateTime? _followingOriginal(ScheduledPayment p) {
  final done = p.materializedThrough;
  var seen = 0;
  for (var k = 0; ; k++) {
    final o = p.recurrence.occurrence(k);
    if (o == null) return null;
    if (done != null && !o.isAfter(done)) continue;
    if (++seen == 2) return o;
  }
}

/// [p] with its next due date moved to [to], within [scope], or a
/// [ShiftOutOfRange] when [to] is out of bounds (tomorrow .. 31 Dec of next
/// year; for `one`, before the following original due date; for `series`, no
/// later than the end date).
ScheduledPayment shiftScheduledPayment(
  ScheduledPayment p, {
  required DateTime to,
  required ShiftScope scope,
  required DateTime today,
}) {
  final date = _day(to);
  final original = p.shift?.from ?? p.originalNextDue;
  if (original == null) throw ShiftOutOfRange(date);
  final effective = _isOneOff(p) ? ShiftScope.series : scope;
  final latest = shiftLatestFor(p, effective, today);
  if (date.isBefore(shiftEarliest(today)) ||
      (latest != null && date.isAfter(latest))) {
    throw ShiftOutOfRange(date);
  }
  if (effective == ShiftScope.one) {
    if (date == original) return p.copyWith(clearShift: true);
    return p.copyWith(shift: (from: original, to: date));
  }
  final r = p.recurrence;
  var end = r.end;
  if (end is CountEnd) {
    final done = p.materializedThrough;
    var remaining = 0;
    for (var k = 0; k < end.n; k++) {
      final o = r.occurrence(k);
      if (o != null && (done == null || o.isAfter(done))) remaining++;
    }
    end = RecurrenceEnd.count(remaining < 1 ? 1 : remaining);
  }
  return p.copyWith(
    recurrence: Recurrence(start: date, interval: r.interval, end: end),
    clearShift: true,
  );
}
