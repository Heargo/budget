import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/forecast/annual_habits.dart';
import '../domain/forecast/balance_forecast.dart';
import '../domain/forecast/month_forecast.dart';
import '../domain/forecast/seasonality.dart';
import '../domain/forecast/spending_classification.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/money.dart';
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

/// Keys of the habits the user deleted.
final deletedHabitsProvider = StreamProvider.autoDispose<Set<String>>(
  (ref) => ref.watch(annualHabitRepositoryProvider).watchDeleted(),
);

/// Keys of the habits that do not count (switched off or deleted). Watches the
/// streams (to rebuild on change) but reads the stored sets, which are never
/// older than the write that triggered a rebuild.
Future<Set<String>> _disabledHabits(Ref ref) async {
  ref
    ..watch(disabledHabitsProvider)
    ..watch(deletedHabitsProvider);
  final repo = ref.read(annualHabitRepositoryProvider);
  final (disabled, deleted) = await (repo.disabled(), repo.deleted()).wait;
  return {...disabled, ...deleted};
}

Future<Set<String>> _deletedHabits(Ref ref) {
  ref.watch(deletedHabitsProvider);
  return ref.read(annualHabitRepositoryProvider).deleted();
}

Future<List<ScheduledPayment>> _scheduled(Ref ref) async {
  final launched = ref.watch(launchMaterializationProvider.future);
  final scheduledNow = ref.watch(scheduledPaymentsProvider);
  await launched;
  return valueOrFirst(
    scheduledNow,
    ref.read(scheduledPaymentRepositoryProvider).watchAll,
  );
}

/// Class of every past expense (scheduled, habit or variable), keyed by
/// transaction id.
final spendingClassesProvider = FutureProvider<Map<String, SpendingClass>>(
  computeSpendingClasses,
);

/// The body of [spendingClassesProvider], computed fresh.
Future<Map<String, SpendingClass>> computeSpendingClasses(Ref ref) async {
  final today = ref.watch(clockProvider).now();
  final transactionsFuture = _history(ref);
  final disabledFuture = _disabledHabits(ref);
  final scheduled = await _scheduled(ref);
  return classifySpending(
    await transactionsFuture,
    scheduled,
    await disabledFuture,
    today,
  );
}

/// Seasonal coefficients of the variable spending, from [transactions]
/// before [before] (all of them when null).
List<double> _variableCoefficients(
  List<Transaction> transactions,
  Map<String, SpendingClass> classes, {
  DateTime? before,
}) => seasonalCoefficients([
  for (final t in transactions)
    if (classes[t.id] == SpendingClass.variable &&
        (before == null || t.date.isBefore(before)))
      t,
]);

/// Seasonal coefficients of the variable spending over the whole history.
Future<List<double>> computeSeasonCoefficients(Ref ref) async {
  final transactionsFuture = _history(ref);
  final classes = await computeSpendingClasses(ref);
  return _variableCoefficients(await transactionsFuture, classes);
}

/// Year of the oldest transaction, or null without history.
Future<int?> computeFirstHistoryYear(Ref ref) async {
  final years = [for (final t in await _history(ref)) t.date.year]..sort();
  return years.firstOrNull;
}

/// Yearly habits detected in the history, each with its on/off switch.
final annualHabitsProvider = FutureProvider<List<AnnualHabitState>>(
  computeAnnualHabits,
);

/// The body of [annualHabitsProvider], so that other providers can compute it
/// fresh instead of reading a cached value.
Future<List<AnnualHabitState>> computeAnnualHabits(Ref ref) async {
  final today = ref.watch(clockProvider).now();
  final transactionsFuture = _history(ref);
  final disabledFuture = _disabledHabits(ref);
  final deletedFuture = _deletedHabits(ref);
  final scheduled = await _scheduled(ref);
  final transactions = await transactionsFuture;
  final disabled = await disabledFuture;
  final deleted = await deletedFuture;
  return [
    for (final habit in detectAnnualHabits(
      transactions,
      today,
      scheduled: scheduled,
    ))
      if (!deleted.contains(habit.key))
        AnnualHabitState(habit: habit, enabled: !disabled.contains(habit.key)),
  ];
}

/// Detected yearly habits the user deleted, for the "restore" sheet.
Future<List<AnnualHabit>> computeDeletedHabits(Ref ref) async {
  final today = ref.watch(clockProvider).now();
  final transactionsFuture = _history(ref);
  final deletedFuture = _deletedHabits(ref);
  final scheduled = await _scheduled(ref);
  final transactions = await transactionsFuture;
  final deleted = await deletedFuture;
  return [
    for (final habit in detectAnnualHabits(
      transactions,
      today,
      scheduled: scheduled,
    ))
      if (deleted.contains(habit.key)) habit,
  ];
}

final monthForecastProvider =
    FutureProvider.family<MonthForecast, AccountFilter>(computeMonthForecast);

/// The body of [monthForecastProvider], so that other providers can compute it
/// fresh instead of reading a cached value.
Future<MonthForecast> computeMonthForecast(
  Ref ref,
  AccountFilter filter,
) async {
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
  final classes = classifySpending(transactions, scheduled, disabled, today);
  final coefficients = _variableCoefficients(
    transactions,
    classes,
    before: monthStart,
  );
  final habits = [
    for (final h in detectAnnualHabits(
      transactions,
      today,
      scheduled: scheduled,
    ))
      if (!disabled.contains(h.key)) h,
  ];
  return forecastMonth(
    today: today,
    transactions: transactions,
    scheduled: scheduled,
    accountFilter: filter,
    seasonalCoefficient: coefficients[today.month - 1],
    variableIds: {
      for (final e in classes.entries)
        if (e.value == SpendingClass.variable) e.key,
    },
    annualHabits: upcomingHabitOccurrences(
      habits: habits,
      transactions: transactions,
      today: today,
      accountFilter: filter,
    ),
  );
}

/// Whether the balance forecast counts the estimated variable spending.
final includeVariableProvider = NotifierProvider<IncludeVariableNotifier, bool>(
  IncludeVariableNotifier.new,
);

class IncludeVariableNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void set(bool value) => state = value;
}

/// The balance forecast of one account over the next 30 days, with the
/// estimated variable spending per day it was computed with.
class AccountBalanceForecast {
  const AccountBalanceForecast({
    required this.forecast,
    required this.dailyVariable,
  });

  final BalanceForecast forecast;
  final Money dailyVariable;
}

final balanceForecastProvider = FutureProvider.autoDispose
    .family<AccountBalanceForecast, String>((ref, accountId) async {
      final today = ref.watch(clockProvider).now();
      final day = DateTime(today.year, today.month, today.day);
      final includeVariable = ref.watch(includeVariableProvider);
      final launched = ref.watch(launchMaterializationProvider.future);
      final scheduledNow = ref.watch(scheduledPaymentsProvider);
      final transactionsFuture = _history(ref);
      final disabledFuture = _disabledHabits(ref);
      final accounts = await valueOrFirst(
        ref.watch(accountsProvider),
        ref.read(accountRepositoryProvider).watchAll,
      );
      final balance = await ref.watch(accountBalanceProvider(accountId).future);
      final month = await ref.watch(
        monthForecastProvider(AccountFilter.account(accountId)).future,
      );
      await launched;
      final (transactions, scheduled) = await (
        transactionsFuture,
        valueOrFirst(
          scheduledNow,
          ref.read(scheduledPaymentRepositoryProvider).watchAll,
        ),
      ).wait;
      final disabled = await disabledFuture;
      final account = accounts.firstWhere((a) => a.id == accountId);
      final monthStart = DateTime(day.year, day.month);
      final classes = classifySpending(
        transactions,
        scheduled,
        disabled,
        today,
      );
      final coefficients = _variableCoefficients(
        transactions,
        classes,
        before: monthStart,
      );
      final habits = [
        for (final h in detectAnnualHabits(
          transactions,
          day,
          scheduled: scheduled,
        ))
          if (!disabled.contains(h.key)) h,
      ];
      final filter = AccountFilter.account(accountId);
      final nextMonth = DateTime(day.year, day.month + 1, 1);
      final occurrences = [
        ...upcomingHabitOccurrences(
          habits: habits,
          transactions: transactions,
          today: day,
          accountFilter: filter,
        ),
        ...upcomingHabitOccurrences(
          habits: habits,
          transactions: transactions,
          today: nextMonth,
          accountFilter: filter,
        ),
      ];
      return AccountBalanceForecast(
        dailyVariable: month.variableDailyAverage,
        forecast: forecastBalance(
          account: account,
          balance: balance,
          today: day,
          scheduled: scheduled,
          habits: occurrences,
          dailyVariable: month.variableDailyAverage,
          coefficients: coefficients,
          includeVariable: includeVariable,
        ),
      );
    });

/// The balance forecast of the accounts [filter] covers: one account's own, or
/// for all accounts the day-by-day sum of every account's forecast (a transfer
/// between two accounts cancels).
final filterBalanceForecastProvider = FutureProvider.autoDispose
    .family<AccountBalanceForecast, AccountFilter>((ref, filter) async {
      final id = filter.accountId;
      if (id != null) return ref.watch(balanceForecastProvider(id).future);
      final accounts = await valueOrFirst(
        ref.watch(accountsProvider),
        ref.read(accountRepositoryProvider).watchAll,
      );
      final parts = [
        for (final a in accounts)
          await ref.watch(balanceForecastProvider(a.id).future),
      ];
      final first = parts.first.forecast.points;
      return AccountBalanceForecast(
        dailyVariable: parts.fold(
          const Money(0),
          (sum, p) => sum + p.dailyVariable,
        ),
        forecast: BalanceForecast(
          points: [
            for (var i = 0; i < first.length; i++)
              BalancePoint(
                date: first[i].date,
                balance: parts.fold(
                  const Money(0),
                  (sum, p) => sum + p.forecast.points[i].balance,
                ),
              ),
          ],
          events: [for (final p in parts) ...p.forecast.events]
            ..sort((a, b) => a.date.compareTo(b.date)),
        ),
      );
    });
