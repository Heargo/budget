import '../model/transaction.dart';
import '../money.dart';
import 'account_filter.dart';
import 'month_forecast.dart';

/// Days around which yearly occurrences must fall to count as one habit.
const _windowDays = 15;

/// Days of the month, for a non-leap year (the habit window ignores leap days).
const _monthLengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

/// Days of a month in which a habit is expected.
class HabitWindow {
  const HabitWindow({
    required this.month,
    required this.startDay,
    required this.endDay,
  });

  final int month;
  final int startDay;
  final int endDay;
}

/// An expense that comes back every year around the same days.
class AnnualHabit {
  const AnnualHabit({
    required this.key,
    required this.label,
    required this.categoryId,
    required this.window,
    required this.estimate,
    required this.occurrences,
    this.accountId,
  });

  /// Stable identifier, used to enable or disable the habit.
  final String key;
  final String label;
  final String? categoryId;
  final HabitWindow window;

  /// Mean yearly amount (positive).
  final Money estimate;

  /// Amount spent (positive) in each year it occurred.
  final Map<int, Money> occurrences;

  /// Account of the latest occurrence.
  final String? accountId;
}

int _dayOfYear(DateTime d) {
  var n = d.day;
  for (var m = 0; m < d.month - 1; m++) {
    n += _monthLengths[m];
  }
  return n;
}

(int, int) _monthDay(int dayOfYear) {
  var left = dayOfYear;
  for (var m = 0; m < 12; m++) {
    if (left <= _monthLengths[m]) return (m + 1, left);
    left -= _monthLengths[m];
  }
  return (12, 31);
}

String _normalize(String label) => label
    .toLowerCase()
    .replaceAll(RegExp(r'[^a-z0-9àâçéèêëîïôûùüÿœ]+'), ' ')
    .trim();

/// Expenses that came back, in the same category (or under the same
/// normalized label when uncategorized), within 15 days of each other, in at
/// least two different years. Scheduled payments, transfers, income and
/// anything after [today] are ignored.
List<AnnualHabit> detectAnnualHabits(
  List<Transaction> history,
  DateTime today,
) {
  final day = DateTime(today.year, today.month, today.day);
  final groups = <String, List<Transaction>>{};
  for (final t in history) {
    if (t.transferId != null || t.amount.cents >= 0) continue;
    if (t.scheduledPaymentId != null) continue;
    if (DateTime(t.date.year, t.date.month, t.date.day).isAfter(day)) continue;
    final group = t.categoryId != null
        ? 'cat:${t.categoryId}'
        : 'label:${_normalize(t.label)}';
    (groups[group] ??= []).add(t);
  }

  final habits = <AnnualHabit>[];
  for (final MapEntry(key: group, value: list) in groups.entries) {
    list.sort((a, b) => _dayOfYear(a.date).compareTo(_dayOfYear(b.date)));
    var i = 0;
    while (i < list.length) {
      final start = _dayOfYear(list[i].date);
      var j = i;
      while (j < list.length &&
          _dayOfYear(list[j].date) - start <= _windowDays) {
        j++;
      }
      final cluster = list.sublist(i, j);
      i = j;
      final habit = _habitOf(group, cluster);
      if (habit != null) habits.add(habit);
    }
  }
  habits.sort((a, b) => a.key.compareTo(b.key));
  return habits;
}

AnnualHabit? _habitOf(String group, List<Transaction> cluster) {
  final perYear = <int, int>{};
  for (final t in cluster) {
    perYear[t.date.year] = (perYear[t.date.year] ?? 0) - t.amount.cents;
  }
  if (perYear.length < 2) return null;

  final days = [for (final t in cluster) _dayOfYear(t.date)];
  final (month, firstDay) = _monthDay(days.reduce((a, b) => a < b ? a : b));
  final (lastMonth, lastDay) = _monthDay(days.reduce((a, b) => a > b ? a : b));
  final latest = cluster.reduce((a, b) => a.date.isAfter(b.date) ? a : b);
  final total = perYear.values.reduce((a, b) => a + b);
  return AnnualHabit(
    key: '$group@$month',
    label: latest.label,
    categoryId: latest.categoryId,
    window: HabitWindow(
      month: month,
      startDay: firstDay,
      endDay: lastMonth == month ? lastDay : _monthLengths[month - 1],
    ),
    estimate: Money((total / perYear.length).round()),
    occurrences: {for (final e in perYear.entries) e.key: Money(e.value)},
    accountId: latest.accountId,
  );
}

/// Where [habits] still expect a spend in the rest of [today]'s month: on the
/// first day of the window that is still ahead. A habit already spent this
/// year (same category, inside its window) is not expected again.
List<AnnualHabitOccurrence> upcomingHabitOccurrences({
  required List<AnnualHabit> habits,
  required List<Transaction> transactions,
  required DateTime today,
  required AccountFilter accountFilter,
}) {
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final result = <AnnualHabitOccurrence>[];
  for (final h in habits) {
    final w = h.window;
    if (w.month != today.month || tomorrow.month != today.month) continue;
    if (h.accountId != null && !accountFilter.matches(h.accountId!)) continue;
    if (w.endDay < tomorrow.day) continue;
    final from = DateTime(today.year, w.month, w.startDay);
    final to = DateTime(today.year, w.month, w.endDay + 1);
    final done = transactions.any(
      (t) =>
          t.categoryId == h.categoryId &&
          (h.categoryId != null ||
              _normalize(t.label) == _normalize(h.label)) &&
          t.amount.cents < 0 &&
          t.transferId == null &&
          t.scheduledPaymentId == null &&
          !t.date.isBefore(from) &&
          t.date.isBefore(to),
    );
    if (done) continue;
    final day = w.startDay > tomorrow.day ? w.startDay : tomorrow.day;
    result.add(
      AnnualHabitOccurrence(
        date: DateTime(today.year, w.month, day),
        amount: h.estimate,
      ),
    );
  }
  return result;
}
