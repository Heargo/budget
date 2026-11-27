import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/model/transaction.dart';
import '../domain/money.dart';
import '../domain/stats/category_breakdown.dart';
import '../domain/stats/cumulative_series.dart';
import '../domain/stats/daily_spending.dart';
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
    required this.series,
    required this.vsAverage,
    required this.vsLastYear,
    required this.lastDays,
  });

  final DateTime today;
  final Money spent;
  final Money forecast;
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
  final (forecast, all) = await (
    ref.watch(monthForecastProvider(filter).future),
    valueOrFirst(
      transactionsNow,
      ref.read(transactionRepositoryProvider).watchAll,
    ),
  ).wait;
  final transactions = <Transaction>[
    for (final t in all)
      if (filter.matches(t.accountId)) t,
  ];
  return Evolution(
    today: today,
    spent: forecast.spent,
    forecast: forecast.total,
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
