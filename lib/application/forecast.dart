import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/forecast/month_forecast.dart';
import 'providers.dart';

final monthForecastProvider =
    FutureProvider.family<MonthForecast, AccountFilter>((ref, filter) async {
      final today = ref.watch(clockProvider).now();
      final transactions = await ref
          .watch(transactionRepositoryProvider)
          .watchAll(
            from: DateTime(today.year, today.month - 3),
            to: DateTime(today.year, today.month + 1),
            accountId: filter.accountId,
          )
          .first;
      final scheduled = await ref
          .watch(scheduledPaymentRepositoryProvider)
          .watchAll(accountId: filter.accountId)
          .first;
      return forecastMonth(
        today: today,
        transactions: transactions,
        scheduled: scheduled,
        accountFilter: filter,
      );
    });
