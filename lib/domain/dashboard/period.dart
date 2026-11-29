import '../money.dart';

enum PeriodUnit { day, week, month, year }

const _monthsFr = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _shortFr = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];
const _shortEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A day, a Monday-to-Sunday week, a month or a year, from its [start].
class Period {
  const Period(this.unit, this.start);

  /// The period of [unit] that holds [date].
  factory Period.containing(PeriodUnit unit, DateTime date) =>
      Period(unit, switch (unit) {
        PeriodUnit.day => DateTime(date.year, date.month, date.day),
        PeriodUnit.week => DateTime(
          date.year,
          date.month,
          date.day - (date.weekday - 1),
        ),
        PeriodUnit.month => DateTime(date.year, date.month),
        PeriodUnit.year => DateTime(date.year),
      });

  final PeriodUnit unit;
  final DateTime start;

  /// First instant after the period.
  DateTime get end => switch (unit) {
    PeriodUnit.day => DateTime(start.year, start.month, start.day + 1),
    PeriodUnit.week => DateTime(start.year, start.month, start.day + 7),
    PeriodUnit.month => DateTime(start.year, start.month + 1),
    PeriodUnit.year => DateTime(start.year + 1),
  };

  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);

  Period get next => Period(unit, end);

  Period get previous => Period(unit, switch (unit) {
    PeriodUnit.day => DateTime(start.year, start.month, start.day - 1),
    PeriodUnit.week => DateTime(start.year, start.month, start.day - 7),
    PeriodUnit.month => DateTime(start.year, start.month - 1),
    PeriodUnit.year => DateTime(start.year - 1),
  });

  /// `Novembre 2026`, `23–29 nov.`, `27 nov.`, `2026` (English: `November
  /// 2026`, `Nov 23–29`, `Nov 27`).
  String label(String locale) {
    final fr = locale == 'fr';
    final short = fr ? _shortFr : _shortEn;
    String dayMonth(DateTime d) => fr
        ? '${d.day} ${short[d.month - 1]}'
        : '${short[d.month - 1]} ${d.day}';
    switch (unit) {
      case PeriodUnit.day:
        return dayMonth(start);
      case PeriodUnit.week:
        final last = DateTime(start.year, start.month, start.day + 6);
        if (last.month != start.month) {
          return '${dayMonth(start)}–${dayMonth(last)}';
        }
        return fr
            ? '${start.day}–${last.day} ${short[last.month - 1]}'
            : '${short[last.month - 1]} ${start.day}–${last.day}';
      case PeriodUnit.month:
        final name = (fr ? _monthsFr : _monthsEn)[start.month - 1];
        return '${name[0].toUpperCase()}${name.substring(1)} ${start.year}';
      case PeriodUnit.year:
        return '${start.year}';
    }
  }

  @override
  bool operator ==(Object other) =>
      other is Period && other.unit == unit && other.start == start;

  @override
  int get hashCode => Object.hash(unit, start);

  @override
  String toString() => 'Period($unit, $start)';
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

// lcm(28, 29, 30, 31): every day's share of a monthly budget is a whole
// number of 1/_lcm cents.
const _lcm = 377580;

/// The budget of [period] from a [monthly] one: a day is a share of its
/// month, a week the sum of its days (so a week across two months mixes
/// both), a year twelve months. Rounded to the cent.
Money budgetFor(Period period, Money monthly) {
  switch (period.unit) {
    case PeriodUnit.month:
      return monthly;
    case PeriodUnit.year:
      return Money(monthly.cents * 12);
    case PeriodUnit.day:
    case PeriodUnit.week:
      final days = period.unit == PeriodUnit.day ? 1 : 7;
      var scaled = 0;
      for (var i = 0; i < days; i++) {
        final d = DateTime(
          period.start.year,
          period.start.month,
          period.start.day + i,
        );
        scaled += monthly.cents * (_lcm ~/ _daysInMonth(d.year, d.month));
      }
      return Money((scaled * 2 + _lcm) ~/ (2 * _lcm));
  }
}

/// The periods of [unit] one can pick, newest first, none in the future:
/// 14 days, 8 weeks, and months or years back to [firstOperation] (only the
/// current one without it).
List<Period> selectablePeriods(
  PeriodUnit unit,
  DateTime today, {
  DateTime? firstOperation,
}) {
  final current = Period.containing(unit, today);
  final count = switch (unit) {
    PeriodUnit.day => 14,
    PeriodUnit.week => 8,
    _ => null,
  };
  final oldest = count == null && firstOperation != null
      ? Period.containing(unit, firstOperation).start
      : null;
  final periods = <Period>[];
  var p = current;
  while (true) {
    periods.add(p);
    if (count != null
        ? periods.length >= count
        : !p.start.isAfter(oldest ?? p.start)) {
      break;
    }
    p = p.previous;
  }
  return periods;
}
