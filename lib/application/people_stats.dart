import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/account_repository.dart';
import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/joint_people.dart';
import '../domain/model/transaction.dart';
import '../domain/stats/people_spending.dart';
import '../domain/transaction_repository.dart';
import 'entry.dart';
import 'providers.dart';

/// The joint accounts, in account order; null while loading.
final jointAccountsProvider = Provider.autoDispose<List<Account>?>((ref) {
  final accounts = ref.watch(accountsProvider).value;
  if (accounts == null) return null;
  return [
    for (final a in accounts)
      if (a.kind == AccountKind.joint) a,
  ];
});

/// The joint account chosen on the People tab; null for the first one.
final peopleAccountChoiceProvider =
    NotifierProvider<PeopleAccountChoice, String?>(PeopleAccountChoice.new);

class PeopleAccountChoice extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String accountId) => state = accountId;
}

/// The joint account the People tab shows.
final peopleAccountProvider = Provider.autoDispose<Account?>((ref) {
  final joint = ref.watch(jointAccountsProvider) ?? const <Account>[];
  final chosen = ref.watch(peopleAccountChoiceProvider);
  for (final a in joint) {
    if (a.id == chosen) return a;
  }
  return joint.isEmpty ? null : joint.first;
});

/// The month chosen on the People tab; null for the current one.
final peopleMonthChoiceProvider =
    NotifierProvider<PeopleMonthChoice, DateTime?>(PeopleMonthChoice.new);

class PeopleMonthChoice extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void select(DateTime month) => state = month;
}

/// What the statistics "People" tab shows.
class PeopleStats {
  const PeopleStats({
    required this.account,
    required this.people,
    required this.months,
    required this.shown,
    required this.detail,
    required this.categories,
  });

  final Account account;
  final JointPeople people;

  /// The last 6 months, the current one last.
  final List<PeopleMonth> months;

  /// The chosen month, one of [months], and what it is made of.
  final PeopleMonth shown;
  final PeopleDetail detail;

  /// Every category, by identifier.
  final Map<String, Category> categories;
}

/// Null while loading or without a joint account.
final peopleStatsProvider = Provider.autoDispose<PeopleStats?>((ref) {
  final account = ref.watch(peopleAccountProvider);
  final all = ref.watch(transactionsProvider).value;
  final categories = ref.watch(categoriesProvider).value;
  final chosen = ref.watch(peopleMonthChoiceProvider);
  final now = ref.watch(clockProvider).now();
  if (account == null || all == null || categories == null) return null;
  final transactions = [
    for (final t in all)
      if (t.accountId == account.id) t,
  ];
  final people = jointPeopleOf(account);
  final months = peopleMonths(transactions, people, now);
  final shown = months.firstWhere(
    (m) => m.month == chosen,
    orElse: () => months.last,
  );
  return PeopleStats(
    account: account,
    people: people,
    months: months,
    shown: shown,
    detail: peopleDetail(transactions, people, shown.month),
    categories: {for (final c in categories) c.id: c},
  );
});

/// Sets who made the operation [transactionId], and nothing else: it is read
/// again, so a change made since it was shown is kept. Does nothing when it
/// was deleted.
Future<void> setDoneBy({
  required TransactionRepository repository,
  required AccountRepository accounts,
  required String transactionId,
  required String? personId,
}) => repository.inTransaction(() async {
  final t = await repository.getById(transactionId);
  if (t == null) return;
  await updateTransaction(
    repository: repository,
    accounts: accounts,
    transaction: Transaction(
      id: t.id,
      accountId: t.accountId,
      date: t.date,
      amount: t.amount,
      categoryId: t.categoryId,
      label: t.label,
      source: t.source,
      transferId: t.transferId,
      scheduledPaymentId: t.scheduledPaymentId,
      bankReference: t.bankReference,
      personId: personId,
    ),
  );
});
