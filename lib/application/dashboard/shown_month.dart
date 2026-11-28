import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../entry.dart';
import '../providers.dart';

/// The month the home screen shows (first of the month); the Clock month at
/// every launch.
final shownMonthProvider = NotifierProvider<ShownMonthNotifier, DateTime>(
  ShownMonthNotifier.new,
);

class ShownMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = ref.read(clockProvider).now();
    return DateTime(now.year, now.month);
  }

  void select(DateTime month) => state = DateTime(month.year, month.month);
}

/// Months with at least one operation, up to the current month, newest first.
final selectableMonthsProvider = FutureProvider<List<DateTime>>((ref) async {
  final now = ref.watch(clockProvider).now();
  final current = DateTime(now.year, now.month);
  final transactions = await valueOrFirst(
    ref.watch(transactionsProvider),
    ref.read(transactionRepositoryProvider).watchAll,
  );
  final months = <DateTime>{
    current,
    for (final t in transactions) DateTime(t.date.year, t.date.month),
  }.where((m) => !m.isAfter(current)).toList()..sort((a, b) => b.compareTo(a));
  return months;
});
