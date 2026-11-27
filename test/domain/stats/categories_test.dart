import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/category_breakdown.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction _tx(
  String id,
  DateTime date,
  int cents,
  String? category, {
  String? transferId,
}) => Transaction(
  id: id,
  accountId: 'acc',
  date: date,
  amount: Money(cents),
  categoryId: category,
  label: id,
  source: TransactionSource.manual,
  transferId: transferId,
);

Category _cat(String id, String name, {int? budget}) => Category(
  id: id,
  type: CategoryType.expense,
  name: name,
  iconId: 'dots',
  colorRef: const ColorRef.palette(0),
  monthlyBudget: budget == null ? null : Money(budget),
  archived: false,
);

final _today = DateTime(2026, 11, 27);

void main() {
  final housing = _cat('housing', 'Logement', budget: 90000);
  final food = _cat('food', 'Courses', budget: 65000);
  final misc = _cat('misc', 'Divers');
  final categories = [housing, food, misc];

  test('sorted by amount descending, with shares of the month total', () {
    final transactions = [
      _tx('f', DateTime(2026, 11, 5), -1250, 'food'),
      _tx('h', DateTime(2026, 11, 3), -3750, 'housing'),
    ];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result.map((c) => c.category.id).toList(), ['housing', 'food']);
    expect(result.map((c) => c.spent.cents).toList(), [3750, 1250]);
    expect(result.map((c) => c.share).toList(), [75, 25]);
  });

  test('shares always add up to 100', () {
    final transactions = [
      _tx('h', DateTime(2026, 11, 3), -89000, 'housing'),
      _tx('f', DateTime(2026, 11, 5), -52690, 'food'),
      _tx('m', DateTime(2026, 11, 6), -14860, 'misc'),
    ];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result.fold<int>(0, (sum, c) => sum + c.share), 100);
  });

  test('income, transfers and other months are left out', () {
    final transactions = [
      _tx('h', DateTime(2026, 11, 3), -2000, 'housing'),
      _tx('income', DateTime(2026, 11, 4), 99999, 'food'),
      _tx('transfer', DateTime(2026, 11, 5), -5000, 'food', transferId: 't'),
      _tx('october', DateTime(2026, 10, 5), -7000, 'food'),
    ];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result, hasLength(1));
    expect(result.single.category.id, 'housing');
    expect(result.single.spent.cents, 2000);
    expect(result.single.share, 100);
  });

  test('gap with the previous month is a rounded signed percent', () {
    final transactions = [
      _tx('h-nov', DateTime(2026, 11, 3), -89000, 'housing'),
      _tx('h-oct', DateTime(2026, 10, 3), -80000, 'housing'),
      _tx('f-nov', DateTime(2026, 11, 5), -5000, 'food'),
      _tx('f-oct', DateTime(2026, 10, 5), -8000, 'food'),
    ];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result[0].category.id, 'housing');
    expect(result[0].vsPreviousMonth, 11);
    expect(result[1].category.id, 'food');
    expect(result[1].vsPreviousMonth, -38);
  });

  test('no spending the previous month: no gap', () {
    final transactions = [_tx('h', DateTime(2026, 11, 3), -89000, 'housing')];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result.single.vsPreviousMonth, isNull);
  });

  test('a category without budget has no budget', () {
    final transactions = [
      _tx('h', DateTime(2026, 11, 3), -89000, 'housing'),
      _tx('m', DateTime(2026, 11, 4), -1000, 'misc'),
    ];

    final result = categoryBreakdown(transactions, categories, _today);

    expect(result[0].category.monthlyBudget, const Money(90000));
    expect(result[1].category.id, 'misc');
    expect(result[1].category.monthlyBudget, isNull);
  });
}
