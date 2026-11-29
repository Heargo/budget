import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftCategoryRepository categories;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DemoData.seed(db);
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db);
  });

  tearDown(() => db.close());

  Future<List<String>> accountIds() async =>
      (await accounts.watchAll().first).map((a) => a.id).toList();

  Future<List<String>> categoryIds(CategoryType type) async =>
      (await categories.watchAll().first)
          .where((c) => c.type == type)
          .map((c) => c.id)
          .toList();

  test('accounts keep their existing order by default', () async {
    expect(await accountIds(), ['acc-current', 'acc-joint', 'acc-savings']);
  });

  test('reorder puts Livret A first and the order is read back', () async {
    await accounts.reorder(['acc-savings', 'acc-current', 'acc-joint']);

    expect(await accountIds(), ['acc-savings', 'acc-current', 'acc-joint']);
    // A fresh repository on the same database sees the persisted order.
    expect(
      (await DriftAccountRepository(
        db,
      ).watchAll().first).map((a) => a.id).toList(),
      ['acc-savings', 'acc-current', 'acc-joint'],
    );
  });

  test('a new account goes last, even after a reorder', () async {
    await accounts.reorder(['acc-savings', 'acc-current', 'acc-joint']);

    await accounts.add(
      const Account(
        id: 'acc-new',
        name: 'Livret jeune',
        shortName: 'Jeune',
        number: '1234',
        kind: AccountKind.savings,
        colorRef: ColorRef.palette(3),
        openingBalance: Money(50000),
      ),
    );

    expect(await accountIds(), [
      'acc-savings',
      'acc-current',
      'acc-joint',
      'acc-new',
    ]);
  });

  test('updating an account keeps its place', () async {
    await accounts.reorder(['acc-savings', 'acc-current', 'acc-joint']);
    final current = (await accounts.getById('acc-current'))!;

    await accounts.update(
      Account(
        id: current.id,
        name: 'Courant renommé',
        shortName: current.shortName,
        number: current.number,
        kind: current.kind,
        colorRef: current.colorRef,
        openingBalance: current.openingBalance,
      ),
    );

    expect(await accountIds(), ['acc-savings', 'acc-current', 'acc-joint']);
  });

  test('categories keep their existing order by default, per type', () async {
    expect(await categoryIds(CategoryType.expense), [
      'cat-groceries',
      'cat-housing',
      'cat-transport',
      'cat-restaurants',
      'cat-leisure',
      'cat-subscriptions',
      'cat-health',
      'cat-misc',
    ]);
    expect(await categoryIds(CategoryType.income), [
      'cat-salary',
      'cat-refund',
      'cat-other-income',
    ]);
  });

  test('reordering expenses leaves the income order untouched', () async {
    await categories.reorder([
      'cat-restaurants',
      'cat-groceries',
      'cat-housing',
      'cat-transport',
      'cat-leisure',
      'cat-subscriptions',
      'cat-health',
      'cat-misc',
    ]);

    expect(await categoryIds(CategoryType.expense), [
      'cat-restaurants',
      'cat-groceries',
      'cat-housing',
      'cat-transport',
      'cat-leisure',
      'cat-subscriptions',
      'cat-health',
      'cat-misc',
    ]);
    expect(await categoryIds(CategoryType.income), [
      'cat-salary',
      'cat-refund',
      'cat-other-income',
    ]);
  });

  test('a new category goes last of its type', () async {
    await categories.reorder([
      'cat-restaurants',
      'cat-groceries',
      'cat-housing',
      'cat-transport',
      'cat-leisure',
      'cat-subscriptions',
      'cat-health',
      'cat-misc',
    ]);

    await categories.upsert(
      const Category(
        id: 'cat-pets',
        type: CategoryType.expense,
        name: 'Animaux',
        iconId: 'heart',
        colorRef: ColorRef.palette(1),
        archived: false,
      ),
    );
    await categories.upsert(
      const Category(
        id: 'cat-gift',
        type: CategoryType.income,
        name: 'Cadeau',
        iconId: 'plus',
        colorRef: ColorRef.palette(1),
        archived: false,
      ),
    );

    expect((await categoryIds(CategoryType.expense)).last, 'cat-pets');
    expect(await categoryIds(CategoryType.income), [
      'cat-salary',
      'cat-refund',
      'cat-other-income',
      'cat-gift',
    ]);
  });

  test('editing a category through upsert keeps its place', () async {
    await categories.reorder([
      'cat-restaurants',
      'cat-groceries',
      'cat-housing',
      'cat-transport',
      'cat-leisure',
      'cat-subscriptions',
      'cat-health',
      'cat-misc',
    ]);

    await categories.upsert(
      const Category(
        id: 'cat-restaurants',
        type: CategoryType.expense,
        name: 'Resto',
        iconId: 'fork',
        colorRef: ColorRef.palette(3),
        monthlyBudget: Money(30000),
        archived: false,
      ),
    );

    expect((await categoryIds(CategoryType.expense)).first, 'cat-restaurants');
  });

  test('archived categories come after the active ones', () async {
    await categories.upsert(
      const Category(
        id: 'cat-groceries',
        type: CategoryType.expense,
        name: 'Courses',
        iconId: 'cart',
        colorRef: ColorRef.palette(0),
        monthlyBudget: Money(65000),
        archived: true,
      ),
    );

    final expenses = await categoryIds(CategoryType.expense);
    expect(expenses.last, 'cat-groceries');
    expect(expenses.first, 'cat-housing');
  });
}
