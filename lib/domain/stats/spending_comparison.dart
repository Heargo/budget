import '../model/transaction.dart';
import 'spending.dart';

int? _percent(int current, int reference) =>
    reference > 0 ? ((current - reference) * 100 / reference).round() : null;

/// Signed percent of this month's spending (through today's day) over the
/// average of the 3 previous months over the same days; null without reference.
int? vsThreeMonthAverage(List<Transaction> transactions, DateTime today) {
  final current = spentThroughDay(
    transactions,
    DateTime(today.year, today.month),
    today.day,
  );
  var total = 0;
  for (var i = 1; i <= 3; i++) {
    total += spentThroughDay(
      transactions,
      DateTime(today.year, today.month - i),
      today.day,
    );
  }
  return _percent(current * 3, total);
}

/// Signed percent of this month's spending over the same month a year ago,
/// over the same days; null without reference.
int? vsSameMonthLastYear(List<Transaction> transactions, DateTime today) {
  final current = spentThroughDay(
    transactions,
    DateTime(today.year, today.month),
    today.day,
  );
  final reference = spentThroughDay(
    transactions,
    DateTime(today.year - 1, today.month),
    today.day,
  );
  return _percent(current, reference);
}
