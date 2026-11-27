import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

/// Spending of one month: what is spent and, for the current month, what the
/// forecast still adds.
class MonthTrend {
  const MonthTrend({
    required this.month,
    required this.actual,
    required this.projected,
  });

  /// First day of the month.
  final DateTime month;
  final Money actual;
  final Money projected;
}

/// Expense totals of the 6 months ending with the month of [today], oldest
/// first. The current month also carries `forecast - spent` (never negative).
List<MonthTrend> monthlyTrend(
  List<Transaction> transactions,
  DateTime today, {
  required Money forecast,
}) {
  final months = [
    for (var i = 5; i >= 0; i--) DateTime(today.year, today.month - i),
  ];
  final totals = <DateTime, int>{for (final m in months) m: 0};
  for (final t in transactions) {
    final key = DateTime(t.date.year, t.date.month);
    final total = totals[key];
    if (total != null) totals[key] = total + expenseCents(t);
  }
  return [
    for (final m in months)
      MonthTrend(
        month: m,
        actual: Money(totals[m]!),
        projected: m == months.last
            ? Money(
                forecast.cents > totals[m]! ? forecast.cents - totals[m]! : 0,
              )
            : const Money(0),
      ),
  ];
}
