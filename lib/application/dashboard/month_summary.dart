import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/dashboard/month_summary.dart';
import '../../domain/forecast/account_filter.dart';
import '../entry.dart';
import '../forecast.dart';
import '../providers.dart';
import 'shown_period.dart';

export '../../domain/dashboard/month_summary.dart';

final monthSummaryProvider = FutureProvider.family<MonthSummary, AccountFilter>(
  (ref, filter) async {
    final today = ref.watch(clockProvider).now();
    final period = ref.watch(shownPeriodProvider);
    // All reads start together: one wait instead of several.
    final transactionsNow = ref.watch(transactionsProvider);
    final scheduledNow = ref.watch(scheduledPaymentsProvider);
    final categoriesNow = ref.watch(categoriesProvider);
    final accountsNow = ref.watch(accountsProvider);
    final (forecast, transactions, scheduled, categories, accounts) = await (
      ref.watch(monthForecastProvider(filter).future),
      valueOrFirst(
        transactionsNow,
        ref.read(transactionRepositoryProvider).watchAll,
      ),
      valueOrFirst(
        scheduledNow,
        ref.read(scheduledPaymentRepositoryProvider).watchAll,
      ),
      valueOrFirst(
        categoriesNow,
        ref.read(categoryRepositoryProvider).watchAll,
      ),
      valueOrFirst(accountsNow, ref.read(accountRepositoryProvider).watchAll),
    ).wait;
    return summarizeMonth(
      today: today,
      filter: filter,
      transactions: transactions,
      scheduled: scheduled,
      categories: categories,
      accounts: accounts,
      forecast: forecast,
      period: period,
    );
  },
);
