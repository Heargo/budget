import '../dashboard/period.dart';
import '../model/transaction.dart';

/// Expense cents (positive) of [t], or 0 for income and internal transfers.
int expenseCents(Transaction t) =>
    t.transferId != null || t.amount.cents >= 0 ? 0 : -t.amount.cents;

/// Spending of [month] (any day of it) from its first day through [untilDay].
int spentThroughDay(
  List<Transaction> transactions,
  DateTime month,
  int untilDay,
) {
  final last = DateTime(month.year, month.month + 1, 0).day;
  final end = DateTime(
    month.year,
    month.month,
    untilDay > last ? last : untilDay,
  );
  final start = DateTime(month.year, month.month);
  var sum = 0;
  for (final t in transactions) {
    final d = DateTime(t.date.year, t.date.month, t.date.day);
    if (d.isBefore(start) || d.isAfter(end)) continue;
    sum += expenseCents(t);
  }
  return sum;
}

/// Expense cents of [transactions] dated within [period].
int spentInPeriod(List<Transaction> transactions, Period period) {
  var sum = 0;
  for (final t in transactions) {
    final d = DateTime(t.date.year, t.date.month, t.date.day);
    if (period.contains(d)) sum += expenseCents(t);
  }
  return sum;
}
