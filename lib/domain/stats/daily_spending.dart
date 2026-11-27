import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

class DaySpending {
  const DaySpending({required this.date, required this.amount});

  final DateTime date;

  /// Positive.
  final Money amount;
}

/// Spending of the 7 days ending [today], oldest first.
List<DaySpending> lastDaysSpending(
  List<Transaction> transactions,
  DateTime today,
) {
  return [
    for (var i = 6; i >= 0; i--)
      () {
        final day = DateTime(today.year, today.month, today.day - i);
        var sum = 0;
        for (final t in transactions) {
          if (t.date.year == day.year &&
              t.date.month == day.month &&
              t.date.day == day.day) {
            sum += expenseCents(t);
          }
        }
        return DaySpending(date: day, amount: Money(sum));
      }(),
  ];
}
