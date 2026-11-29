import 'package:budget/domain/budget/budget_allocation.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

Account _account(String id, int? budget) => Account(
  id: id,
  name: id,
  shortName: id,
  number: '0000',
  kind: AccountKind.current,
  colorRef: const ColorRef.palette(0),
  openingBalance: const Money(0),
  monthlyBudget: budget == null ? null : Money(budget),
);

Category _category(
  String id,
  int? budget, {
  CategoryType type = CategoryType.expense,
  bool archived = false,
}) => Category(
  id: id,
  type: type,
  name: id,
  iconId: 'dots',
  colorRef: const ColorRef.palette(0),
  monthlyBudget: budget == null ? null : Money(budget),
  archived: archived,
);

void main() {
  final accounts = [_account('a', 150000), _account('b', 110000)];

  group('budgetAllocation', () {
    test('accounts 2 600 EUR, categories 2 450 EUR: 150 EUR unallocated', () {
      final r = budgetAllocation(accounts, [
        _category('c1', 200000),
        _category('c2', 45000),
      ]);

      expect(r.accountsTotal, const Money(260000));
      expect(r.categoriesTotal, const Money(245000));
      expect(r.gap, const Money(15000));
      expect(r.state, AllocationState.unallocated);
    });

    test('categories 2 670 EUR: over by 70 EUR', () {
      final r = budgetAllocation(accounts, [
        _category('c1', 200000),
        _category('c2', 67000),
      ]);

      expect(r.categoriesTotal, const Money(267000));
      expect(r.gap, const Money(7000));
      expect(r.state, AllocationState.over);
    });

    test('equal totals: balanced, no gap', () {
      final r = budgetAllocation(accounts, [
        _category('c1', 200000),
        _category('c2', 60000),
      ]);

      expect(r.gap, const Money(0));
      expect(r.state, AllocationState.balanced);
    });

    test('archived and income categories do not count', () {
      final r = budgetAllocation(accounts, [
        _category('c1', 200000),
        _category('old', 99000, archived: true),
        _category('salary', 50000, type: CategoryType.income),
      ]);

      expect(r.categoriesTotal, const Money(200000));
      expect(r.state, AllocationState.unallocated);
      expect(r.gap, const Money(60000));
    });

    test('lists the active expense categories without a budget', () {
      final r = budgetAllocation(accounts, [
        _category('c1', 200000),
        _category('c2', null),
        _category('c3', null),
        _category('old', null, archived: true),
        _category('salary', null, type: CategoryType.income),
      ]);

      expect(r.withoutBudget.map((c) => c.id), ['c2', 'c3']);
    });

    test('accounts without a budget add nothing to the total', () {
      final r = budgetAllocation(
        [_account('a', 100000), _account('b', null)],
        [_category('c1', 100000)],
      );

      expect(r.accountsTotal, const Money(100000));
      expect(r.state, AllocationState.balanced);
    });
  });

  group('shownBudget', () {
    final categories = [
      _category('c1', 200000),
      _category('c2', 45000),
      _category('old', 99000, archived: true),
      _category('salary', 50000, type: CategoryType.income),
    ];

    test('no account budget: the sum of the categories, for any filter', () {
      final none = [_account('a', null), _account('b', null)];

      expect(
        shownBudget(const AccountFilter.all(), none, categories),
        const Money(245000),
      );
      expect(
        shownBudget(const AccountFilter.account('a'), none, categories),
        const Money(245000),
      );
    });

    test('a filtered account with a budget shows its own budget', () {
      expect(
        shownBudget(const AccountFilter.account('a'), accounts, categories),
        const Money(150000),
      );
    });

    test('a filtered account without a budget shows the categories', () {
      final mixed = [_account('a', 150000), _account('b', null)];

      expect(
        shownBudget(const AccountFilter.account('b'), mixed, categories),
        const Money(245000),
      );
    });

    test('all accounts: the sum of the account budgets when there is one', () {
      expect(
        shownBudget(const AccountFilter.all(), accounts, categories),
        const Money(260000),
      );
      final mixed = [_account('a', 150000), _account('b', null)];
      expect(
        shownBudget(const AccountFilter.all(), mixed, categories),
        const Money(150000),
      );
    });
  });
}
