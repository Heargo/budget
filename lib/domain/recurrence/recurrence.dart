enum IntervalUnit { day, week, month }

/// "Every [n] [unit]s".
class Interval {
  const Interval(this.n, this.unit) : assert(n >= 1, 'n must be at least 1');

  final int n;
  final IntervalUnit unit;

  @override
  bool operator ==(Object other) =>
      other is Interval && other.n == n && other.unit == unit;

  @override
  int get hashCode => Object.hash(n, unit);

  @override
  String toString() => 'Interval($n, ${unit.name})';
}

/// How a recurrence stops: never, on a date (inclusive), or after n occurrences.
sealed class RecurrenceEnd {
  const RecurrenceEnd();

  const factory RecurrenceEnd.never() = NeverEnd;
  const factory RecurrenceEnd.until(DateTime date) = UntilEnd;
  const factory RecurrenceEnd.count(int n) = CountEnd;
}

final class NeverEnd extends RecurrenceEnd {
  const NeverEnd();

  @override
  bool operator ==(Object other) => other is NeverEnd;

  @override
  int get hashCode => 0;
}

final class UntilEnd extends RecurrenceEnd {
  const UntilEnd(this.date);

  final DateTime date;

  @override
  bool operator ==(Object other) => other is UntilEnd && other.date == date;

  @override
  int get hashCode => date.hashCode;
}

final class CountEnd extends RecurrenceEnd {
  const CountEnd(this.n) : assert(n >= 1, 'n must be at least 1');

  final int n;

  @override
  bool operator ==(Object other) => other is CountEnd && other.n == n;

  @override
  int get hashCode => n.hashCode;
}

class Recurrence {
  const Recurrence({
    required this.start,
    required this.interval,
    required this.end,
  });

  final DateTime start;
  final Interval interval;
  final RecurrenceEnd end;

  /// The [k]th occurrence (from 0), computed from [start]; null past the end.
  DateTime? occurrence(int k) {
    if (k < 0) return null;
    final e = end;
    if (e is CountEnd && k >= e.n) return null;
    final date = _raw(k);
    if (e is UntilEnd && date.isAfter(e.date)) return null;
    return date;
  }

  /// The [k]th occurrence of the recurrence extended before [start] (negative
  /// [k]) or past its end: no end is applied.
  DateTime extendedOccurrence(int k) => _raw(k);

  DateTime _raw(int k) {
    final steps = interval.n * k;
    switch (interval.unit) {
      case IntervalUnit.day:
        return DateTime(start.year, start.month, start.day + steps);
      case IntervalUnit.week:
        return DateTime(start.year, start.month, start.day + 7 * steps);
      case IntervalUnit.month:
        final months = start.year * 12 + (start.month - 1) + steps;
        final year = months ~/ 12;
        final month = months % 12 + 1;
        final lastDay = DateTime(year, month + 1, 0).day;
        return DateTime(year, month, start.day > lastDay ? lastDay : start.day);
    }
  }

  /// Occurrences in [from] (inclusive) .. [to] (exclusive).
  List<DateTime> occurrences({required DateTime from, required DateTime to}) {
    final result = <DateTime>[];
    for (var k = 0; ; k++) {
      final date = occurrence(k);
      if (date == null || !date.isBefore(to)) break;
      if (!date.isBefore(from)) result.add(date);
    }
    return result;
  }

  /// The final occurrence, or null when the recurrence never ends.
  DateTime? get last {
    final e = end;
    switch (e) {
      case NeverEnd():
        return null;
      case CountEnd():
        return occurrence(e.n - 1);
      case UntilEnd():
        DateTime? result;
        for (var k = 0; ; k++) {
          final date = occurrence(k);
          if (date == null) return result;
          result = date;
        }
    }
  }
}

/// UI frequency shortcuts, all expressible as a [Recurrence].
class RecurrencePreset {
  const RecurrencePreset._(this._interval) : _custom = false;

  RecurrencePreset.custom(int n, IntervalUnit unit)
    : _interval = Interval(n, unit),
      _custom = true;

  static const once = RecurrencePreset._(null);
  static const weekly = RecurrencePreset._(Interval(1, IntervalUnit.week));
  static const biweekly = RecurrencePreset._(Interval(2, IntervalUnit.week));
  static const monthly = RecurrencePreset._(Interval(1, IntervalUnit.month));
  static const quarterly = RecurrencePreset._(Interval(3, IntervalUnit.month));
  static const semiannual = RecurrencePreset._(Interval(6, IntervalUnit.month));
  static const yearly = RecurrencePreset._(Interval(12, IntervalUnit.month));

  final Interval? _interval;
  final bool _custom;

  /// The interval, or null for [once].
  Interval? get interval => _interval;

  Recurrence toRecurrence({
    required DateTime start,
    RecurrenceEnd end = const RecurrenceEnd.never(),
  }) {
    final i = _interval;
    if (i == null) {
      return Recurrence(
        start: start,
        interval: const Interval(1, IntervalUnit.day),
        end: const RecurrenceEnd.count(1),
      );
    }
    return Recurrence(start: start, interval: i, end: end);
  }

  @override
  bool operator ==(Object other) =>
      other is RecurrencePreset &&
      other._interval == _interval &&
      other._custom == _custom;

  @override
  int get hashCode => Object.hash(_interval, _custom);
}
