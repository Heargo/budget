import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/budget/budget_allocation.dart';
import '../domain/forecast/account_filter.dart';
import '../domain/forecast/annual_habits.dart';
import '../domain/model/transaction.dart';
import '../domain/money.dart';
import '../domain/stats/category_breakdown.dart';
import '../domain/stats/cumulative_series.dart';
import '../domain/stats/daily_spending.dart';
import '../domain/stats/monthly_trend.dart';
import '../domain/stats/spending_comparison.dart';
import 'entry.dart';
import 'forecast.dart';
import 'providers.dart';

export '../domain/stats/category_breakdown.dart' show CategorySpending;

/// What the statistics "Evolution" tab shows for one account filter.
class Evolution {
  const Evolution({
    required this.today,
    required this.spent,
    required this.forecast,
    required this.budget,
    required this.series,
    required this.vsAverage,
    required this.vsLastYear,
    required this.lastDays,
  });

  final DateTime today;
  final Money spent;
  final Money forecast;

  /// The budget shown for the filter (see `shownBudget`).
  final Money budget;
  final CumulativeSeries series;
  final int? vsAverage;
  final int? vsLastYear;
  final List<DaySpending> lastDays;
}

final evolutionProvider = FutureProvider.family<Evolution, AccountFilter>((
  ref,
  filter,
) async {
  final now = ref.watch(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  final transactionsNow = ref.watch(transactionsProvider);
  final categoriesNow = ref.watch(categoriesProvider);
  final accountsNow = ref.watch(accountsProvider);
  final (forecast, all, categories, accounts) = await (
    ref.watch(monthForecastProvider(filter).future),
    valueOrFirst(
      transactionsNow,
      ref.read(transactionRepositoryProvider).watchAll,
    ),
    valueOrFirst(categoriesNow, ref.read(categoryRepositoryProvider).watchAll),
    valueOrFirst(accountsNow, ref.read(accountRepositoryProvider).watchAll),
  ).wait;
  final transactions = <Transaction>[
    for (final t in all)
      if (filter.matches(t.accountId)) t,
  ];
  return Evolution(
    today: today,
    spent: forecast.spent,
    forecast: forecast.total,
    budget: shownBudget(filter, accounts, categories),
    series: cumulativeSeries(
      transactions,
      DateTime(today.year, today.month),
      today,
      forecast: forecast.total,
    ),
    vsAverage: vsThreeMonthAverage(transactions, today),
    vsLastYear: vsSameMonthLastYear(transactions, today),
    lastDays: lastDaysSpending(transactions, today),
  );
});

/// The month's spending by category for one account filter.
final categoryBreakdownProvider =
    FutureProvider.family<List<CategorySpending>, AccountFilter>((
      ref,
      filter,
    ) async {
      final now = ref.watch(clockProvider).now();
      final today = DateTime(now.year, now.month, now.day);
      final transactionsNow = ref.watch(transactionsProvider);
      final categoriesNow = ref.watch(categoriesProvider);
      final (all, categories) = await (
        valueOrFirst(
          transactionsNow,
          ref.read(transactionRepositoryProvider).watchAll,
        ),
        valueOrFirst(
          categoriesNow,
          ref.read(categoryRepositoryProvider).watchAll,
        ),
      ).wait;
      return categoryBreakdown(
        [
          for (final t in all)
            if (filter.matches(t.accountId)) t,
        ],
        categories,
        today,
      );
    });

/// What the statistics "Season" tab shows: the monthly coefficients, the
/// highlighted months and the yearly habits.
class Season {
  const Season({
    required this.coefficients,
    required this.currentMonth,
    required this.nextMonth,
    required this.habits,
    required this.deletedHabits,
    required this.forecast,
  });

  /// Spending coefficient of each calendar month (index 0 = January).
  final List<double> coefficients;
  final int currentMonth;
  final int nextMonth;
  final List<AnnualHabitState> habits;

  /// Habits the user deleted, offered for restoring.
  final List<AnnualHabit> deletedHabits;

  /// Forecast of the current month.
  final Money forecast;

  /// Habits worth showing (at least 50 EUR), largest first.
  List<AnnualHabitState> get visibleHabits => [
    for (final h in habits)
      if (h.habit.estimate.cents >= _visibleHabitCents) h,
  ];

  /// Habits folded under "N other habits".
  List<AnnualHabitState> get foldedHabits => [
    for (final h in habits)
      if (h.habit.estimate.cents < _visibleHabitCents) h,
  ];
}

const _visibleHabitCents = 5000;

final seasonProvider = FutureProvider.family<Season, AccountFilter>((
  ref,
  filter,
) async {
  final today = ref.watch(clockProvider).now();
  // Rebuilds when a habit is switched.
  ref
    ..watch(disabledHabitsProvider)
    ..watch(deletedHabitsProvider);
  final (forecast, habits, deletedHabits, coefficients) = await (
    computeMonthForecast(ref, filter),
    computeAnnualHabits(ref),
    computeDeletedHabits(ref),
    computeSeasonCoefficients(ref),
  ).wait;
  return Season(
    coefficients: coefficients,
    currentMonth: today.month,
    nextMonth: today.month % 12 + 1,
    // Largest estimate first.
    habits: [
      ...habits,
    ]..sort((a, b) => b.habit.estimate.cents.compareTo(a.habit.estimate.cents)),
    deletedHabits: deletedHabits,
    forecast: forecast.total,
  );
});

/// What the statistics "Trend" tab shows: the last 6 months and the budget.
class Trend {
  const Trend({required this.months, required this.budget});

  final List<MonthTrend> months;

  /// The budget shown for the filter (see `shownBudget`).
  final Money budget;
}

final trendProvider = FutureProvider.family<Trend, AccountFilter>((
  ref,
  filter,
) async {
  final now = ref.watch(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  final transactionsNow = ref.watch(transactionsProvider);
  final categoriesNow = ref.watch(categoriesProvider);
  final accountsNow = ref.watch(accountsProvider);
  final (forecast, all, categories, accounts) = await (
    ref.watch(monthForecastProvider(filter).future),
    valueOrFirst(
      transactionsNow,
      ref.read(transactionRepositoryProvider).watchAll,
    ),
    valueOrFirst(categoriesNow, ref.read(categoryRepositoryProvider).watchAll),
    valueOrFirst(accountsNow, ref.read(accountRepositoryProvider).watchAll),
  ).wait;
  return Trend(
    months: monthlyTrend(
      [
        for (final t in all)
          if (filter.matches(t.accountId)) t,
      ],
      today,
      forecast: forecast.total,
    ),
    budget: shownBudget(filter, accounts, categories),
  );
});
