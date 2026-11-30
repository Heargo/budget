import '../model/transaction.dart';
import '../stats/spending.dart';

/// What was spent in the month of [today], by account and by category.
class MonthSpent {
  const MonthSpent({required this.byAccount, required this.byCategory});

  const MonthSpent.empty() : byAccount = const {}, byCategory = const {};

  /// Expense cents per account id.
  final Map<String, int> byAccount;

  /// Expense cents per category id, all accounts together.
  final Map<String, int> byCategory;
}

/// Expenses of the month of [today]; income and internal transfers are left
/// out.
MonthSpent monthSpent(List<Transaction> transactions, DateTime today) {
  final byAccount = <String, int>{};
  final byCategory = <String, int>{};
  for (final t in transactions) {
    if (t.date.year != today.year || t.date.month != today.month) continue;
    final cents = expenseCents(t);
    if (cents == 0) continue;
    byAccount[t.accountId] = (byAccount[t.accountId] ?? 0) + cents;
    final category = t.categoryId;
    if (category != null) {
      byCategory[category] = (byCategory[category] ?? 0) + cents;
    }
  }
  return MonthSpent(byAccount: byAccount, byCategory: byCategory);
}
