import '../forecast/account_filter.dart';
import '../model/account.dart';
import '../model/category.dart';
import '../money.dart';

enum AllocationState { unallocated, balanced, over }

/// How the category budgets compare with the account budgets.
class BudgetAllocation {
  const BudgetAllocation({
    required this.accountsTotal,
    required this.categoriesTotal,
    required this.gap,
    required this.state,
    required this.withoutBudget,
  });

  final Money accountsTotal;
  final Money categoriesTotal;

  /// Absolute difference between the two totals.
  final Money gap;
  final AllocationState state;

  /// Active expense categories that have no budget.
  final List<Category> withoutBudget;
}

bool _counts(Category c) => c.type == CategoryType.expense && !c.archived;

Money _categoriesTotal(List<Category> categories) => Money(
  categories
      .where(_counts)
      .fold(0, (sum, c) => sum + (c.monthlyBudget?.cents ?? 0)),
);

BudgetAllocation budgetAllocation(
  List<Account> accounts,
  List<Category> categories,
) {
  final accountsTotal = Money(
    accounts.fold(0, (sum, a) => sum + (a.monthlyBudget?.cents ?? 0)),
  );
  final categoriesTotal = _categoriesTotal(categories);
  final diff = accountsTotal.cents - categoriesTotal.cents;
  return BudgetAllocation(
    accountsTotal: accountsTotal,
    categoriesTotal: categoriesTotal,
    gap: Money(diff.abs()),
    state: diff > 0
        ? AllocationState.unallocated
        : diff < 0
        ? AllocationState.over
        : AllocationState.balanced,
    withoutBudget: [
      for (final c in categories)
        if (_counts(c) && c.monthlyBudget == null) c,
    ],
  );
}

/// The monthly budget displayed for [filter]: the account's own budget (or
/// the sum of the account budgets for all accounts) when one is set, else
/// the sum of the expense category budgets.
Money shownBudget(
  AccountFilter filter,
  List<Account> accounts,
  List<Category> categories,
) {
  final id = filter.accountId;
  if (id != null) {
    for (final a in accounts) {
      if (a.id == id && a.monthlyBudget != null) return a.monthlyBudget!;
    }
    return _categoriesTotal(categories);
  }
  final budgets = [
    for (final a in accounts)
      if (a.monthlyBudget != null) a.monthlyBudget!.cents,
  ];
  if (budgets.isEmpty) return _categoriesTotal(categories);
  return Money(budgets.fold(0, (a, b) => a + b));
}
