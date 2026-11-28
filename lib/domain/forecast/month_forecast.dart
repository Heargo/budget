import '../model/scheduled_payment.dart';
import '../model/transaction.dart';
import '../money.dart';
import 'account_filter.dart';

/// An expected yearly expense falling on [date]; [amount] is positive.
class AnnualHabitOccurrence {
  const AnnualHabitOccurrence({
    required this.date,
    required this.amount,
    this.label = '',
  });

  final DateTime date;
  final Money amount;
  final String label;
}

/// Forecast of the month's spending. All amounts are positive expenses.
class MonthForecast {
  const MonthForecast({
    required this.spent,
    required this.variableDailyAverage,
    required this.remainingDays,
    required this.remainingScheduled,
    required this.habitsPart,
    required this.total,
  });

  final Money spent;
  final Money variableDailyAverage;
  final int remainingDays;
  final Money remainingScheduled;
  final Money habitsPart;
  final Money total;
}

MonthForecast forecastMonth({
  required DateTime today,
  required List<Transaction> transactions,
  required List<ScheduledPayment> scheduled,
  required AccountFilter accountFilter,
  double seasonalCoefficient = 1,
  List<AnnualHabitOccurrence> annualHabits = const [],
  Set<String>? variableIds,
}) {
  final day = DateTime(today.year, today.month, today.day);
  final monthStart = DateTime(day.year, day.month);
  final nextMonthStart = DateTime(day.year, day.month + 1);
  final historyStart = DateTime(day.year, day.month - 3);
  final historyDays = monthStart.difference(historyStart).inDays;
  final remainingDays = nextMonthStart.difference(day).inDays - 1;

  var spent = 0;
  var variableHistory = 0;
  for (final t in transactions) {
    if (!accountFilter.matches(t.accountId)) continue;
    if (t.transferId != null || t.amount.cents >= 0) continue;
    final d = DateTime(t.date.year, t.date.month, t.date.day);
    if (!d.isBefore(monthStart) && !d.isAfter(day)) {
      spent -= t.amount.cents;
    } else if (!d.isBefore(historyStart) &&
        d.isBefore(monthStart) &&
        (variableIds != null
            ? variableIds.contains(t.id)
            : t.scheduledPaymentId == null)) {
      variableHistory -= t.amount.cents;
    }
  }

  final dailyAverage = variableHistory / historyDays;

  var remainingScheduled = 0;
  final tomorrow = DateTime(day.year, day.month, day.day + 1);
  for (final p in scheduled) {
    if (!p.active) continue;
    if (!accountFilter.matches(p.accountId)) continue;
    if (p.amount.cents >= 0) continue;
    if (p.kind == ScheduledPaymentKind.transfer ||
        p.kind == ScheduledPaymentKind.income) {
      continue;
    }
    final done = p.materializedThrough;
    for (final o in p.recurrence.occurrences(
      from: tomorrow,
      to: nextMonthStart,
    )) {
      if (done != null && !o.isAfter(done)) continue;
      remainingScheduled -= p.amount.cents;
    }
  }

  var habits = 0;
  for (final h in annualHabits) {
    final d = DateTime(h.date.year, h.date.month, h.date.day);
    if (!d.isBefore(tomorrow) && d.isBefore(nextMonthStart)) {
      habits += h.amount.cents;
    }
  }

  final variablePart = (dailyAverage * remainingDays * seasonalCoefficient)
      .round();
  return MonthForecast(
    spent: Money(spent),
    variableDailyAverage: Money(dailyAverage.round()),
    remainingDays: remainingDays,
    remainingScheduled: Money(remainingScheduled),
    habitsPart: Money(habits),
    total: Money(spent + variablePart + remainingScheduled + habits),
  );
}
