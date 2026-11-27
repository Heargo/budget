import 'package:intl/intl.dart';

import '../../../domain/recurrence/describe.dart';
import '../../../domain/recurrence/recurrence.dart';
import '../../../l10n/app_localizations.dart';

/// [date] moved by [months], the day clamped to the target month's length.
DateTime addMonths(DateTime date, int months) {
  final total = date.year * 12 + (date.month - 1) + months;
  final year = total ~/ 12;
  final month = total % 12 + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  return DateTime(year, month, date.day > lastDay ? lastDay : date.day);
}

/// Safety bound when counting the occurrences of an `until` end.
const _maxCount = 10000;

String _unitLabel(AppLocalizations l10n, IntervalUnit unit) => switch (unit) {
  IntervalUnit.day => l10n.unitDays,
  IntervalUnit.week => l10n.unitWeeks,
  IntervalUnit.month => l10n.unitMonths,
};

String _intervalLabel(AppLocalizations l10n, Interval i) {
  switch ((i.unit, i.n)) {
    case (IntervalUnit.day, 1):
      return l10n.repeatDaily;
    case (IntervalUnit.week, 1):
      return l10n.repeatWeekly;
    case (IntervalUnit.week, 2):
      return l10n.repeatBiweekly;
    case (IntervalUnit.month, 1):
      return l10n.repeatMonthly;
    case (IntervalUnit.month, 3):
      return l10n.repeatQuarterly;
    case (IntervalUnit.month, 6):
      return l10n.repeatSemiannual;
    case (IntervalUnit.month, 12):
      return l10n.repeatYearly;
  }
  return l10n.repeatEveryN(i.n, _unitLabel(l10n, i.unit));
}

/// "Tous les 10 jours · 3 fois, dernière le 17 déc. 2026".
String repeatSummary(
  Recurrence r, {
  required DateTime today,
  required AppLocalizations l10n,
  required String locale,
}) {
  final d = describe(r, today: today);
  if (d.preset == RecurrencePreset.once) return l10n.repeatOnce;
  final base = _intervalLabel(l10n, d.interval);
  final full = DateFormat.yMMMd(locale);
  final end = d.end;
  switch (end) {
    case NeverEnd():
      return base;
    case CountEnd():
      final last = d.last;
      return last == null
          ? base
          : l10n.repeatSummaryCount(base, end.n, full.format(last));
    case UntilEnd():
      var count = 0;
      while (count < _maxCount && r.occurrence(count) != null) {
        count++;
      }
      return l10n.repeatSummaryUntil(base, full.format(end.date), count);
  }
}

/// "Prochaines : 27 nov. · 7 déc. · 17 déc." (4 dates at most, no year).
String nextDatesLine(
  Recurrence r, {
  required DateTime today,
  required AppLocalizations l10n,
  required String locale,
}) {
  final d = describe(r, today: today, nextCount: 4);
  final short = DateFormat.MMMd(locale);
  return l10n.repeatNextDates(
    d.nextOccurrences.map((date) => short.format(date)).join(' · '),
  );
}
