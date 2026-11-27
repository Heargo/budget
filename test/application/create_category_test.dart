import 'package:budget/application/categories.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Gives the test a `Ref`, which `createCategory` takes like the screens'.
final _refProvider = Provider<Ref>((ref) => ref);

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

  Future<Category> create({
    CategoryType type = CategoryType.expense,
    String name = 'Vacances',
    String iconId = 'vacances',
    ColorRef colorRef = const ColorRef.palette(3),
    String? monthlyBudget,
  }) => createCategory(
    container.read(_refProvider),
    type: type,
    name: name,
    iconId: iconId,
    colorRef: colorRef,
    monthlyBudget: monthlyBudget,
  );

  Future<CategoryRow> row(String name) =>
      (db.select(db.categories)..where((c) => c.name.equals(name))).getSingle();

  test('Vacances, expense, sun icon, palette 4, budget "150,5" is written '
      'with 15 050 cents and palette(3)', () async {
    final created = await create(monthlyBudget: '150,5');

    final r = await row('Vacances');
    expect(r.id, created.id);
    expect(r.type, 'expense');
    expect(r.iconId, 'vacances');
    expect(r.colorIndex, 3);
    expect(r.colorArgb, isNull);
    expect(r.monthlyBudget, 15050);
    expect(r.archived, isFalse);
    expect(created.colorRef, const ColorRef.palette(3));
    expect(created.monthlyBudget?.cents, 15050);
  });

  test('a custom colour 0xFFFF8800 is stored as ColorRef.custom', () async {
    final created = await create(
      name: 'Perso',
      colorRef: const ColorRef.custom(0xFFFF8800),
    );

    final r = await row('Perso');
    expect(r.colorArgb, 0xFFFF8800);
    expect(r.colorIndex, isNull);
    expect(created.colorRef, const ColorRef.custom(0xFFFF8800));
  });

  test('the budget accepts a dot, and an empty budget means none', () async {
    await create(name: 'Point', monthlyBudget: '150.5');
    await create(name: 'Vide', monthlyBudget: '');
    await create(name: 'Absent');

    expect((await row('Point')).monthlyBudget, 15050);
    expect((await row('Vide')).monthlyBudget, isNull);
    expect((await row('Absent')).monthlyBudget, isNull);
  });

  test('an income category is written with the income type and no '
      'budget', () async {
    await create(
      type: CategoryType.income,
      name: 'Prime',
      iconId: 'travail',
      colorRef: const ColorRef.palette(0),
    );

    final r = await row('Prime');
    expect(r.type, 'income');
    expect(r.iconId, 'travail');
    expect(r.monthlyBudget, isNull);
  });

  test('a created category shows up in categoriesProvider without any '
      'manual invalidation', () async {
    final seen = <List<String>>[];
    container.listen(categoriesProvider, (_, next) {
      final names = next.value?.map((c) => c.name).toList();
      if (names != null) seen.add(names);
    }, fireImmediately: true);
    final before = await container.read(categoriesProvider.future);
    expect(before.map((c) => c.name), isNot(contains('Vacances')));

    final created = await create(monthlyBudget: '150,5');
    // Let the in-memory database emit the new rows.
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final after = container.read(categoriesProvider).value!;
    expect(after.map((c) => c.id), contains(created.id));
    expect(after.singleWhere((c) => c.id == created.id).name, 'Vacances');
    expect(seen.last, contains('Vacances'));
  });
}
