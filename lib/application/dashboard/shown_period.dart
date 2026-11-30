import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/dashboard/period.dart';
import '../../domain/model/transaction.dart';
import '../../domain/stats/spending.dart';
import '../entry.dart';
import '../providers.dart';
import 'account_filter.dart';

/// The period the home screen shows; the Clock month at every launch.
final shownPeriodProvider = NotifierProvider<ShownPeriodNotifier, Period>(
  ShownPeriodNotifier.new,
);

class ShownPeriodNotifier extends Notifier<Period> {
  @override
  Period build() =>
      Period.containing(PeriodUnit.month, ref.read(clockProvider).now());

  void select(Period period) => state = period;
}

/// The periods of a unit one can pick, newest first, none in the future.
final selectablePeriodsProvider =
    FutureProvider.family<List<Period>, PeriodUnit>((ref, unit) async {
      final now = ref.watch(clockProvider).now();
      final transactions = await valueOrFirst(
        ref.watch(transactionsProvider),
        ref.read(transactionRepositoryProvider).watchAll,
      );
      DateTime? first;
      for (final t in transactions) {
        if (first == null || t.date.isBefore(first)) first = t.date;
      }
      // Months always go back 6 months, like the mockup.
      if (unit == PeriodUnit.month) {
        final floor = DateTime(now.year, now.month - 5);
        if (first == null || first.isAfter(floor)) first = floor;
      }
      return selectablePeriods(unit, now, firstOperation: first);
    });

/// A selectable period with what was spent in it (account filter applied).
typedef PeriodEntry = ({Period period, int spent});

final selectablePeriodEntriesProvider =
    FutureProvider.family<List<PeriodEntry>, PeriodUnit>((ref, unit) async {
      final periods = await ref.watch(selectablePeriodsProvider(unit).future);
      final filter = ref.watch(accountFilterProvider);
      final all = await valueOrFirst(
        ref.watch(transactionsProvider),
        ref.read(transactionRepositoryProvider).watchAll,
      );
      final List<Transaction> matching = [
        for (final t in all)
          if (filter.matches(t.accountId)) t,
      ];
      return [
        for (final period in periods)
          (period: period, spent: spentInPeriod(matching, period)),
      ];
    });
