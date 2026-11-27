import 'package:budget/application/categories.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await demoDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<CategoryRow> row(String id) =>
      (db.select(db.categories)..where((c) => c.id.equals(id))).getSingle();

  Future<void> edit({
    String id = 'cat-groceries',
    CategoryType type = CategoryType.expense,
    String name = 'Courses',
    String monthlyBudget = '650',
  }) => updateCategory(
    container.read(useCaseRefProvider),
    id: id,
    type: type,
    name: name,
    iconId: 'courses',
    colorRef: const ColorRef.palette(1),
    monthlyBudget: monthlyBudget,
  );

  test('Courses budget 650 -> "700,50" is written as 70 050 cents', () async {
    await edit(monthlyBudget: '700,50');

    final r = await row('cat-groceries');
    expect(r.monthlyBudget, 70050);
    expect(r.name, 'Courses');
    expect(r.archived, isFalse);
  });

  test('renaming and recolouring is written', () async {
    await edit(name: '  Épicerie ');

    final r = await row('cat-groceries');
    expect(r.name, 'Épicerie');
    expect(r.colorIndex, 1);
  });

  test('changing the type of Courses, which has operations, throws a '
      'BudgetError and writes nothing', () async {
    final before = await row('cat-groceries');

    await expectLater(
      edit(type: CategoryType.income, name: 'Autre', monthlyBudget: ''),
      throwsA(isA<BudgetError>()),
    );

    final after = await row('cat-groceries');
    expect(after.type, 'expense');
    expect(after.name, before.name);
    expect(after.monthlyBudget, 65000);
  });

  test('a category without operations can change type', () async {
    final created = await createCategory(
      container.read(useCaseRefProvider),
      type: CategoryType.expense,
      name: 'Vide',
      iconId: 'loisirs',
      colorRef: const ColorRef.palette(0),
    );

    await edit(
      id: created.id,
      type: CategoryType.income,
      name: 'Vide',
      monthlyBudget: '',
    );

    expect((await row(created.id)).type, 'income');
  });

  test('archiving Courses keeps its operations and statistics but drops '
      'it from the entry list', () async {
    final txBefore = await (db.select(
      db.transactions,
    )..where((t) => t.categoryId.equals('cat-groceries'))).get();
    expect(txBefore, isNotEmpty);

    await archiveCategory(container.read(useCaseRefProvider), 'cat-groceries');

    expect((await row('cat-groceries')).archived, isTrue);
    final txAfter = await (db.select(
      db.transactions,
    )..where((t) => t.categoryId.equals('cat-groceries'))).get();
    expect(txAfter, hasLength(txBefore.length));

    // A StreamProvider emits only while it is listened to.
    container.listen(categoriesProvider, (_, _) {});
    final all = await container.read(categoriesProvider.future);
    expect(
      all.where((c) => c.id == 'cat-groceries' && c.archived),
      hasLength(1),
    );
    final entryList = all.where((c) => !c.archived).map((c) => c.id);
    expect(entryList, isNot(contains('cat-groceries')));

    final breakdown = await container.read(
      categoryBreakdownProvider(const AccountFilter.all()).future,
    );
    expect(breakdown.map((s) => s.category.id), contains('cat-groceries'));
  });
}
