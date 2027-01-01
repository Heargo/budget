import 'package:collection/collection.dart';

import '../model/joint_people.dart';
import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

/// Expenses split between « Moi », the other person and those to be set.
abstract class PeopleShares {
  const PeopleShares({
    required this.me,
    required this.other,
    required this.unset,
  });

  final Money me;
  final Money other;

  /// Expenses without a person, or with one foreign to the account.
  final Money unset;

  Money get total => me + other + unset;

  /// The biggest of the three.
  Money get largest => Money(
    [me.cents, other.cents, unset.cents].reduce((a, b) => a > b ? a : b),
  );

  /// Rounded percent of [part] in the total; 0 without any expense.
  int percentOf(Money part) =>
      total.cents == 0 ? 0 : (part.cents * 100 / total.cents).round();
}

/// The shares of one month.
class PeopleMonth extends PeopleShares {
  const PeopleMonth({
    required this.month,
    required super.me,
    required super.other,
    required super.unset,
  });

  /// First day of the month.
  final DateTime month;
}

/// The shares of one category; [categoryId] is null without a category.
class PeopleCategory extends PeopleShares {
  const PeopleCategory({
    required this.categoryId,
    required super.me,
    required super.other,
    required super.unset,
  });

  final String? categoryId;
}

/// What one month is made of.
class PeopleDetail {
  const PeopleDetail({required this.categories, required this.unset});

  /// Biggest first.
  final List<PeopleCategory> categories;

  /// The expenses to be set, newest first.
  final List<Transaction> unset;
}

enum _Share { me, other, unset }

_Share _shareOf(Transaction t, JointPeople people) {
  if (t.personId == people.me) return _Share.me;
  return people.people.any((p) => p.id == t.personId)
      ? _Share.other
      : _Share.unset;
}

/// Cents per [_Share] of the expenses [transactions].
List<int> _sum(Iterable<Transaction> transactions, JointPeople people) {
  final sums = [0, 0, 0];
  for (final t in transactions) {
    sums[_shareOf(t, people).index] += expenseCents(t);
  }
  return sums;
}

Iterable<Transaction> _expensesOf(
  List<Transaction> transactions,
  DateTime month,
) => transactions.where(
  (t) =>
      t.date.year == month.year &&
      t.date.month == month.month &&
      expenseCents(t) > 0,
);

/// The 6 months ending with the month of [today], oldest first, for the
/// [transactions] of one joint account.
List<PeopleMonth> peopleMonths(
  List<Transaction> transactions,
  JointPeople people,
  DateTime today,
) => [
  for (var i = 5; i >= 0; i--)
    _month(transactions, people, DateTime(today.year, today.month - i)),
];

PeopleMonth _month(
  List<Transaction> transactions,
  JointPeople people,
  DateTime month,
) {
  final sums = _sum(_expensesOf(transactions, month), people);
  return PeopleMonth(
    month: month,
    me: Money(sums[0]),
    other: Money(sums[1]),
    unset: Money(sums[2]),
  );
}

/// The categories and the expenses to be set of [month], for the
/// [transactions] of one joint account.
PeopleDetail peopleDetail(
  List<Transaction> transactions,
  JointPeople people,
  DateTime month,
) {
  final expenses = _expensesOf(transactions, month).toList();
  final categories = <PeopleCategory>[
    for (final entry in groupBy(expenses, (t) => t.categoryId).entries)
      _category(entry.key, _sum(entry.value, people)),
  ];
  final unset = [
    for (final t in expenses)
      if (_shareOf(t, people) == _Share.unset) t,
  ];
  // Stable sorts: equal items keep the order they came in.
  mergeSort<PeopleCategory>(
    categories,
    compare: (a, b) => b.total.cents.compareTo(a.total.cents),
  );
  mergeSort<Transaction>(unset, compare: (a, b) => b.date.compareTo(a.date));
  return PeopleDetail(categories: categories, unset: unset);
}

PeopleCategory _category(String? id, List<int> sums) => PeopleCategory(
  categoryId: id,
  me: Money(sums[0]),
  other: Money(sums[1]),
  unset: Money(sums[2]),
);
