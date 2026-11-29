import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/dashboard/period.dart';
import '../entry.dart';
import '../providers.dart';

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
      return selectablePeriods(unit, now, firstOperation: first);
    });
