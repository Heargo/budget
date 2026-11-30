import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

class CumulativePoint {
  const CumulativePoint({required this.day, required this.amount});

  final int day;
  final Money amount;
}

class CumulativeSeries {
  const CumulativeSeries({
    required this.actual,
    required this.projection,
    this.average,
    this.lastYear,
  });

  /// One point per day from the 1st through today.
  final List<CumulativePoint> actual;

  /// From (today, spent) to (last day of the month, forecast).
  final List<CumulativePoint> projection;

  /// Cumulative average of the 3 previous months, one point per day of the
  /// month; null without any spending in them.
  final List<CumulativePoint>? average;

  /// Cumulative spending of the same month a year ago, one point per day;
  /// null without any spending in it.
  final List<CumulativePoint>? lastYear;
}

CumulativeSeries cumulativeSeries(
  List<Transaction> transactions,
  DateTime month,
  DateTime today, {
  required Money forecast,
}) {
  final actual = [
    for (var d = 1; d <= today.day; d++)
      CumulativePoint(
        day: d,
        amount: Money(spentThroughDay(transactions, month, d)),
      ),
  ];
  final lastDay = DateTime(month.year, month.month + 1, 0).day;
  final hasAverage = [
    for (var i = 1; i <= 3; i++)
      spentThroughDay(transactions, DateTime(month.year, month.month - i), 31),
  ].any((c) => c > 0);
  final lastYearMonth = DateTime(month.year - 1, month.month);
  final hasLastYear = spentThroughDay(transactions, lastYearMonth, 31) > 0;
  return CumulativeSeries(
    average: hasAverage
        ? [
            for (var d = 1; d <= lastDay; d++)
              CumulativePoint(
                day: d,
                amount: Money((_sum3(transactions, month, d) / 3).round()),
              ),
          ]
        : null,
    lastYear: hasLastYear
        ? [
            for (var d = 1; d <= lastDay; d++)
              CumulativePoint(
                day: d,
                amount: Money(spentThroughDay(transactions, lastYearMonth, d)),
              ),
          ]
        : null,
    actual: actual,
    projection: [
      actual.last,
      CumulativePoint(day: lastDay, amount: forecast),
    ],
  );
}

int _sum3(List<Transaction> transactions, DateTime month, int day) => [
  for (var i = 1; i <= 3; i++)
    spentThroughDay(transactions, DateTime(month.year, month.month - i), day),
].fold(0, (a, b) => a + b);

/// The cumulative amount of [points] on [day], linear between two points;
/// null before the first point or after the last one.
Money? cumulativeAtDay(List<CumulativePoint> points, int day) {
  if (points.isEmpty || day < points.first.day || day > points.last.day) {
    return null;
  }
  for (var i = 0; i < points.length; i++) {
    final b = points[i];
    if (b.day == day) return b.amount;
    if (b.day > day) {
      final a = points[i - 1];
      final t = (day - a.day) / (b.day - a.day);
      return Money(
        (a.amount.cents + (b.amount.cents - a.amount.cents) * t).round(),
      );
    }
  }
  return null;
}
