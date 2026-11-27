import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

class CumulativePoint {
  const CumulativePoint({required this.day, required this.amount});

  final int day;
  final Money amount;
}

class CumulativeSeries {
  const CumulativeSeries({required this.actual, required this.projection});

  /// One point per day from the 1st through today.
  final List<CumulativePoint> actual;

  /// From (today, spent) to (last day of the month, forecast).
  final List<CumulativePoint> projection;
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
  return CumulativeSeries(
    actual: actual,
    projection: [
      actual.last,
      CumulativePoint(day: lastDay, amount: forecast),
    ],
  );
}
