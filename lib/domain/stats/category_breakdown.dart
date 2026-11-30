import '../model/category.dart';
import '../model/transaction.dart';
import '../money.dart';
import 'spending.dart';

/// One category's spending in the month of "today".
class CategorySpending {
  const CategorySpending({
    required this.category,
    required this.spent,
    required this.share,
    required this.vsPreviousMonth,
  });

  final Category category;
  final Money spent;

  /// Percent of the month's total spending; shares add up to 100.
  final int share;

  /// Rounded signed percent against the previous month; null without spending
  /// the previous month.
  final int? vsPreviousMonth;
}

/// Spending of the month of [today] by category, biggest first. Income and
/// internal transfers are left out. With [includeEmpty], every active expense
/// category is listed, those without spending of the month last.
List<CategorySpending> categoryBreakdown(
  List<Transaction> transactions,
  List<Category> categories,
  DateTime today, {
  bool includeEmpty = false,
}) {
  final previous = DateTime(today.year, today.month - 1);
  final current = <String, int>{};
  final before = <String, int>{};
  for (final t in transactions) {
    final id = t.categoryId;
    final cents = expenseCents(t);
    if (id == null || cents == 0) continue;
    if (t.date.year == today.year && t.date.month == today.month) {
      current[id] = (current[id] ?? 0) + cents;
    } else if (t.date.year == previous.year && t.date.month == previous.month) {
      before[id] = (before[id] ?? 0) + cents;
    }
  }

  final rows = <(Category, int)>[
    for (final c in categories)
      if ((current[c.id] ?? 0) > 0 ||
          includeEmpty && c.type == CategoryType.expense && !c.archived)
        (c, current[c.id] ?? 0),
  ]..sort((a, b) => b.$2.compareTo(a.$2));

  final total = rows.fold<int>(0, (sum, r) => sum + r.$2);
  final shares = _shares([for (final r in rows) r.$2], total);

  return [
    for (var i = 0; i < rows.length; i++)
      CategorySpending(
        category: rows[i].$1,
        spent: Money(rows[i].$2),
        share: shares[i],
        vsPreviousMonth: (before[rows[i].$1.id] ?? 0) == 0
            ? null
            : ((rows[i].$2 - before[rows[i].$1.id]!) *
                      100 /
                      before[rows[i].$1.id]!)
                  .round(),
      ),
  ];
}

/// Percent shares of [amounts] by largest remainder, so they add up to 100.
List<int> _shares(List<int> amounts, int total) {
  if (total == 0) return [for (final _ in amounts) 0];
  final shares = [for (final a in amounts) a * 100 ~/ total];
  final order = List<int>.generate(amounts.length, (i) => i)
    ..sort((a, b) {
      final byRemainder = (amounts[b] * 100 % total).compareTo(
        amounts[a] * 100 % total,
      );
      return byRemainder != 0 ? byRemainder : a.compareTo(b);
    });
  var left = 100 - shares.fold<int>(0, (s, v) => s + v);
  for (final i in order) {
    if (left <= 0) break;
    shares[i]++;
    left--;
  }
  return shares;
}

/// Total spending of [items], the centre of the donut.
Money categoriesTotal(List<CategorySpending> items) =>
    Money(items.fold<int>(0, (sum, c) => sum + c.spent.cents));
