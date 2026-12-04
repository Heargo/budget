import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/dashboard/month_summary.dart';
import '../../domain/forecast/account_filter.dart';
import '../../domain/model/account.dart';
import '../../domain/money.dart';
import '../entry.dart';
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
    final (transactions, scheduled, categories, accounts) = await (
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
    final balance = await _balanceOf(ref, filter, accounts);
    return summarizeMonth(
      today: today,
      filter: filter,
      transactions: transactions,
      scheduled: scheduled,
      categories: categories,
      accounts: accounts,
      balance: balance,
      period: period,
    );
  },
);

Future<Money> _balanceOf(
  Ref ref,
  AccountFilter filter,
  List<Account> accounts,
) async {
  final ids = [
    for (final a in accounts)
      if (filter.matches(a.id)) a.id,
  ];
  final balances = await Future.wait([
    for (final id in ids) ref.watch(accountBalanceProvider(id).future),
  ]);
  return balances.fold<Money>(const Money(0), (sum, b) => sum + b);
}
