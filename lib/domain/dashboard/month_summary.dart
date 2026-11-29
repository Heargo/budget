import '../budget/budget_allocation.dart';
import '../forecast/account_filter.dart';
import '../forecast/month_forecast.dart';
import '../model/account.dart';
import '../model/category.dart';
import '../model/scheduled_payment.dart';
import '../model/transaction.dart';
import '../money.dart';
import 'period.dart';

enum ForecastStatus { onTrack, tight, overrun }

class CategorySpend {
  const CategorySpend({
    required this.category,
    required this.spent,
    this.budgetPercent,
  });

  final Category category;
  final Money spent;

  /// Null when the category has no budget.
  final int? budgetPercent;
}

/// A scheduled expense still due this month; [amount] is negative.
class UpcomingPayment {
  const UpcomingPayment({
    required this.label,
    required this.amount,
    required this.date,
    required this.accountId,
  });

  final String label;
  final Money amount;
  final DateTime date;
  final String accountId;
}

/// What the home screen shows for one period and one account filter.
class MonthSummary {
  const MonthSummary({
    required this.spent,
    required this.budget,
    required this.budgetPercent,
    required this.forecast,
    required this.forecastStatus,
    required this.remaining,
    required this.perDay,
    required this.topCategories,
    required this.upcoming,
    required this.recent,
    this.hasForecast = true,
    this.isCurrent = true,
    this.monthlyAverage,
  });

  final Money spent;
  final Money budget;
  final int budgetPercent;
  final Money forecast;
  final ForecastStatus forecastStatus;
  final Money remaining;
  final Money perDay;
  final List<CategorySpend> topCategories;
  final List<UpcomingPayment> upcoming;
  final List<Transaction> recent;

  /// True only for the current month; other periods show real figures only.
  final bool hasForecast;

  /// True when the period holds today: the remaining budget makes sense.
  final bool isCurrent;

  /// Spent / months elapsed; only for a year.
  final Money? monthlyAverage;
}

ForecastStatus forecastStatusOf(Money forecast, Money budget) {
  if (forecast.cents * 100 <= budget.cents * 95) return ForecastStatus.onTrack;
  if (forecast.cents <= budget.cents) return ForecastStatus.tight;
  return ForecastStatus.overrun;
}

/// [transactions] must be newest first (ties: most recently added first), as
/// the repository returns them.
MonthSummary summarizeMonth({
  required DateTime today,
  required AccountFilter filter,
  required List<Transaction> transactions,
  required List<ScheduledPayment> scheduled,
  required List<Category> categories,
  List<Account> accounts = const [],
  required MonthForecast forecast,
  Period? period,
}) {
  final day = DateTime(today.year, today.month, today.day);
  final shown = period ?? Period.containing(PeriodUnit.month, day);
  final isCurrent = shown.contains(day);
  final isMonth = shown.unit == PeriodUnit.month;
  final showsForecast = isMonth && isCurrent;

  final expenseCategories = categories.where(
    (c) => c.type == CategoryType.expense && !c.archived,
  );
  final budget = budgetFor(shown, shownBudget(filter, accounts, categories));

  final matching = transactions.where((t) => filter.matches(t.accountId));
  final spentByCategory = <String, int>{};
  var spent = 0;
  for (final t in matching) {
    if (t.transferId != null || t.amount.cents >= 0) continue;
    final d = DateTime(t.date.year, t.date.month, t.date.day);
    if (!shown.contains(d) || d.isAfter(day)) continue;
    spent -= t.amount.cents;
    final id = t.categoryId;
    if (id != null) {
      spentByCategory[id] = (spentByCategory[id] ?? 0) - t.amount.cents;
    }
  }

  int? percent(int cents, int of) => of > 0 ? (cents * 100 / of).round() : null;

  final byId = {for (final c in expenseCategories) c.id: c};
  final top = [
    for (final e in spentByCategory.entries)
      if (byId[e.key] != null)
        CategorySpend(
          category: byId[e.key]!,
          spent: Money(e.value),
          budgetPercent: percent(
            e.value,
            byId[e.key]!.monthlyBudget?.cents ?? 0,
          ),
        ),
  ]..sort((a, b) => b.spent.cents.compareTo(a.spent.cents));

  final remaining = Money(budget.cents > spent ? budget.cents - spent : 0);
  final daysLeft = switch (shown.unit) {
    PeriodUnit.month => forecast.remainingDays + 1,
    PeriodUnit.week => DateTime.utc(
      shown.end.year,
      shown.end.month,
      shown.end.day,
    ).difference(DateTime.utc(day.year, day.month, day.day)).inDays,
    _ => 1,
  };

  final upcoming = <UpcomingPayment>[];
  for (final p in showsForecast ? scheduled : const <ScheduledPayment>[]) {
    if (!p.active || !filter.matches(p.accountId) || p.amount.cents >= 0) {
      continue;
    }
    if (p.kind != ScheduledPaymentKind.bill &&
        p.kind != ScheduledPaymentKind.subscription) {
      continue;
    }
    final done = p.materializedThrough;
    for (final o in p.recurrence.occurrences(from: day, to: shown.end)) {
      if (done != null && !o.isAfter(done)) continue;
      upcoming.add(
        UpcomingPayment(
          label: p.label,
          amount: p.amount,
          date: o,
          accountId: p.accountId,
        ),
      );
    }
  }
  upcoming.sort((a, b) => a.date.compareTo(b.date));

  final recent = showsForecast
      ? matching
      : matching.where((t) => shown.contains(t.date));

  final monthsElapsed = isCurrent ? day.month : 12;

  return MonthSummary(
    hasForecast: showsForecast,
    isCurrent: isCurrent,
    monthlyAverage: shown.unit == PeriodUnit.year
        ? Money((spent * 2 + monthsElapsed) ~/ (2 * monthsElapsed))
        : null,
    spent: Money(spent),
    budget: budget,
    budgetPercent: percent(spent, budget.cents) ?? 0,
    forecast: showsForecast ? forecast.total : Money(spent),
    forecastStatus: forecastStatusOf(
      showsForecast ? forecast.total : Money(spent),
      budget,
    ),
    remaining: isCurrent ? remaining : const Money(0),
    perDay: isCurrent && daysLeft > 0
        ? Money(remaining.cents ~/ daysLeft)
        : const Money(0),
    topCategories: top.take(4).toList(),
    upcoming: upcoming,
    recent: recent.take(6).toList(),
  );
}
