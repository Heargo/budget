import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/forecast/month_forecast.dart';
import 'entry.dart';
import 'providers.dart';
import 'scheduled.dart';

final monthForecastProvider =
    FutureProvider.family<MonthForecast, AccountFilter>((ref, filter) async {
      final today = ref.watch(clockProvider).now();
      final launched = ref.watch(launchMaterializationProvider.future);
      final transactionsNow = ref.watch(transactionsProvider);
      final scheduledNow = ref.watch(scheduledPaymentsProvider);
      await launched;
      final (transactions, scheduled) = await (
        valueOrFirst(
          transactionsNow,
          ref.read(transactionRepositoryProvider).watchAll,
        ),
        valueOrFirst(
          scheduledNow,
          ref.read(scheduledPaymentRepositoryProvider).watchAll,
        ),
      ).wait;
      return forecastMonth(
        today: today,
        transactions: transactions,
        scheduled: scheduled,
        accountFilter: filter,
      );
    });
