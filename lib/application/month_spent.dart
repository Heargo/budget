import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/budget/month_spent.dart';
import 'entry.dart';
import 'providers.dart';

export '../domain/budget/month_spent.dart' show MonthSpent;

/// What was spent this month, by account and by category.
final monthSpentProvider = Provider.autoDispose<MonthSpent>((ref) {
  final now = ref.watch(clockProvider).now();
  final transactions = ref.watch(transactionsProvider).value;
  if (transactions == null) return const MonthSpent.empty();
  return monthSpent(transactions, DateTime(now.year, now.month, now.day));
});
