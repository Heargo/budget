import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/forecast/annual_habits.dart';
import '../domain/forecast/month_forecast.dart';
import '../domain/forecast/seasonality.dart';
import '../domain/model/transaction.dart';
import 'entry.dart';
import 'providers.dart';
import 'scheduled.dart';

/// A detected yearly habit and whether it counts in the forecast.
class AnnualHabitState {
  const AnnualHabitState({required this.habit, required this.enabled});

  final AnnualHabit habit;
  final bool enabled;
}

Future<List<Transaction>> _history(Ref ref) async {
  final transactionsNow = ref.watch(transactionsProvider);
  return valueOrFirst(
    transactionsNow,
    ref.read(transactionRepositoryProvider).watchAll,
  );
}

/// Keys of the habits the user switched off.
final disabledHabitsProvider = StreamProvider.autoDispose<Set<String>>(
  (ref) => ref.watch(annualHabitRepositoryProvider).watchDisabled(),
);

Future<Set<String>> _disabledHabits(Ref ref) => valueOrFirst(
  ref.watch(disabledHabitsProvider),
  ref.read(annualHabitRepositoryProvider).watchDisabled,
);

/// Yearly habits detected in the history, each with its on/off switch.
final annualHabitsProvider = FutureProvider<List<AnnualHabitState>>((
  ref,
) async {
  final today = ref.watch(clockProvider).now();
  final transactionsFuture = _history(ref);
  final disabledFuture = _disabledHabits(ref);
  final transactions = await transactionsFuture;
  final disabled = await disabledFuture;
  return [
    for (final habit in detectAnnualHabits(transactions, today))
      AnnualHabitState(habit: habit, enabled: !disabled.contains(habit.key)),
  ];
});

final monthForecastProvider =
    FutureProvider.family<MonthForecast, AccountFilter>((ref, filter) async {
      final today = ref.watch(clockProvider).now();
      final launched = ref.watch(launchMaterializationProvider.future);
      final scheduledNow = ref.watch(scheduledPaymentsProvider);
      final transactionsFuture = _history(ref);
      final disabledFuture = _disabledHabits(ref);
      await launched;
      final (transactions, scheduled) = await (
        transactionsFuture,
        valueOrFirst(
          scheduledNow,
          ref.read(scheduledPaymentRepositoryProvider).watchAll,
        ),
      ).wait;
      final disabled = await disabledFuture;
      final monthStart = DateTime(today.year, today.month);
      final coefficients = seasonalCoefficients([
        for (final t in transactions)
          if (t.date.isBefore(monthStart)) t,
      ]);
      final habits = [
        for (final h in detectAnnualHabits(transactions, today))
          if (!disabled.contains(h.key)) h,
      ];
      return forecastMonth(
        today: today,
        transactions: transactions,
        scheduled: scheduled,
        accountFilter: filter,
        seasonalCoefficient: coefficients[today.month - 1],
        annualHabits: upcomingHabitOccurrences(
          habits: habits,
          transactions: transactions,
          today: today,
          accountFilter: filter,
        ),
      );
    });
