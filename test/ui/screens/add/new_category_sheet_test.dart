import 'package:budget/application/palette.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/ui/app.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/category_icons.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  // Let the in-memory database finish its real async work, then rebuild.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openAddScreen(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await _openAddScreen(tester);
  await tester.tap(find.text('+ Nouvelle'));
  await tester.pumpAndSettle();
}

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

Future<void> _tapInSheet(WidgetTester tester, Finder f) async {
  await tester.tap(_inSheet(f));
  await tester.pumpAndSettle();
}

Future<void> _enterName(WidgetTester tester, String name) async {
  await tester.enterText(_inSheet(find.widgetWithText(TextField, 'Nom')), name);
  await tester.pump();
}

Future<void> _create(WidgetTester tester) async {
  await _tapInSheet(tester, find.text('Créer la catégorie'));
  await _settle(tester);
}

Future<List<CategoryRow>> _categories(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => db.select(db.categories).get()))!;

Future<void> _pickCustomColour(WidgetTester tester, String code) async {
  await _tapInSheet(tester, find.byTooltip('Couleur personnalisée'));
  await tester.enterText(find.widgetWithText(TextField, 'Code couleur'), code);
  await tester.pump();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

/// The colour of the circle in the grid tile named [name].
Future<Color?> _tileColor(WidgetTester tester, String name) async {
  final grid = find.descendant(
    of: find.byType(GridView),
    matching: find.byType(Scrollable),
  );
  // Back to the start of the horizontally scrolling grid, then forward.
  await tester.drag(grid, const Offset(3000, 0));
  await tester.pumpAndSettle();
  if (find.text(name).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(name),
      100,
      scrollable: grid,
      maxScrolls: 50,
    );
  }
  // The tile background carries the category colour (mockup).
  final tile = find.ancestor(
    of: find.text(name),
    matching: find.byType(Material),
  );
  return tester.widget<Material>(tile.first).color;
}

/// Scrolls the sheet to the icon [id] and taps it.
Future<void> _pickIcon(WidgetTester tester, String id) async {
  final icon = _inSheet(find.byKey(Key('category.icon.$id')));
  await tester.ensureVisible(icon);
  await tester.pumpAndSettle();
  await tester.tap(icon);
  await tester.pumpAndSettle();
}

const _groupTitlesFr = [
  'Quotidien',
  'Maison',
  'Transport',
  'Santé et soin',
  'Loisirs',
  'Famille et proches',
  'Argent',
  'Divers',
];

void main() {
  testWidgets('"+ Nouvelle" opens the sheet with its form', (tester) async {
    await pumpApp(tester);
    await _openAddScreen(tester);

    await tester.tap(find.text('+ Nouvelle'));
    await tester.pumpAndSettle();

    expect(_inSheet(find.text('Nouvelle catégorie')), findsOneWidget);
    expect(_inSheet(find.text('Dépense')), findsOneWidget);
    expect(_inSheet(find.text('Revenu')), findsOneWidget);
    expect(_inSheet(find.widgetWithText(TextField, 'Nom')), findsOneWidget);
    expect(_inSheet(find.text('Icône')), findsOneWidget);
    expect(_inSheet(find.text('Couleur')), findsOneWidget);
    for (final title in _groupTitlesFr) {
      expect(_inSheet(find.text(title)), findsOneWidget, reason: title);
    }
    final ids = [for (final g in categoryIconGroups) ...g.iconIds];
    expect(ids.length, greaterThanOrEqualTo(50));
    for (final id in ids) {
      expect(
        _inSheet(find.byKey(Key('category.icon.$id'))),
        findsOneWidget,
        reason: id,
      );
    }
    for (var i = 1; i <= 8; i++) {
      expect(_inSheet(find.byTooltip('Couleur $i')), findsOneWidget);
    }
    expect(_inSheet(find.byTooltip('Couleur personnalisée')), findsOneWidget);
    expect(
      _inSheet(find.widgetWithText(TextField, 'Budget mensuel')),
      findsOneWidget,
    );
    expect(_inSheet(find.text('Créer la catégorie')), findsOneWidget);
  });

  testWidgets('Vacances, sun icon, palette 4, budget "150,5" is created and '
      'selected in the grid', (tester) async {
    final db = await pumpApp(tester);
    final before = (await _categories(tester, db)).map((c) => c.id).toSet();
    await _openSheet(tester);

    await _enterName(tester, 'Vacances');
    await _pickIcon(tester, 'vacances');
    await _tapInSheet(tester, find.byTooltip('Couleur 4'));
    await tester.enterText(
      _inSheet(find.widgetWithText(TextField, 'Budget mensuel')),
      '150,5',
    );
    await tester.pump();
    await _create(tester);

    final added = (await _categories(
      tester,
      db,
    )).where((c) => !before.contains(c.id)).toList();
    expect(added, hasLength(1));
    expect(added.single.name, 'Vacances');
    expect(added.single.type, 'expense');
    expect(added.single.iconId, 'vacances');
    expect(added.single.colorIndex, 3);
    expect(added.single.colorArgb, isNull);
    expect(added.single.monthlyBudget, 15050);
    expect(find.text('Nouvelle catégorie'), findsNothing);

    // It is the selected category: an expense saved now lands in it.
    final txBefore = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.map((t) => t.id).toSet();
    await tester.enterText(find.byKey(const Key('add.amount')), '12');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    final txs = (await tester.runAsync(() => db.select(db.transactions).get()))!
        .where((t) => !txBefore.contains(t.id))
        .toList();
    expect(txs, hasLength(1));
    expect(txs.single.categoryId, added.single.id);
    expect(txs.single.amount, -1200);
  });

  testWidgets('a custom colour #FF8800 is stored as ColorRef.custom', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = (await _categories(tester, db)).map((c) => c.id).toSet();
    await _openSheet(tester);

    await _enterName(tester, 'Perso');
    await _pickCustomColour(tester, '#FF8800');
    await _create(tester);

    final added = (await _categories(
      tester,
      db,
    )).where((c) => !before.contains(c.id)).toList();
    expect(added, hasLength(1));
    expect(added.single.name, 'Perso');
    expect(added.single.colorArgb, 0xFFFF8800);
    expect(added.single.colorIndex, isNull);
  });

  testWidgets('an empty name shows a message and creates nothing', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = await _categories(tester, db);
    await _openSheet(tester);

    await _create(tester);

    expect(find.text('Donnez un nom à la catégorie'), findsOneWidget);
    expect(_inSheet(find.text('Nouvelle catégorie')), findsOneWidget);
    expect(await _categories(tester, db), hasLength(before.length));
  });

  testWidgets('an income category has no budget field', (tester) async {
    await pumpApp(tester);
    await _openSheet(tester);
    expect(
      _inSheet(find.widgetWithText(TextField, 'Budget mensuel')),
      findsOneWidget,
    );

    await _tapInSheet(tester, find.text('Revenu'));

    expect(
      _inSheet(find.widgetWithText(TextField, 'Budget mensuel')),
      findsNothing,
    );
  });

  testWidgets('switching palette changes the colour of a palette(i) category '
      'but not of a custom one', (tester) async {
    await pumpApp(tester);
    await _openSheet(tester);
    await _enterName(tester, 'Perso');
    await _pickCustomColour(tester, '#FF8800');
    await _create(tester);
    // Restaurants is palette(3) in the demo data; select another tile so that
    // neither tile is drawn in its selected style.
    await tester.drag(
      find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Scrollable),
      ),
      const Offset(3000, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();

    expect(
      await _tileColor(tester, 'Restaurants'),
      Palettes.pastel.categoryColors[3],
    );
    expect(await _tileColor(tester, 'Perso'), const Color(0xFFFF8800));

    await ProviderScope.containerOf(tester.element(find.byType(BudgetApp)))
        .read(paletteProvider.notifier)
        .select(PaletteId.sunset);
    await _settle(tester);

    expect(
      await _tileColor(tester, 'Restaurants'),
      Palettes.sunset.categoryColors[3],
    );
    expect(await _tileColor(tester, 'Perso'), const Color(0xFFFF8800));
  });

  testWidgets('every icon has a tooltip label and a target of at least 48 dp', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);
    await _openSheet(tester);

    for (final id in [for (final g in categoryIconGroups) ...g.iconIds]) {
      final icon = _inSheet(find.byKey(Key('category.icon.$id')));
      await tester.ensureVisible(icon);
      await tester.pumpAndSettle();
      final size = tester.getSize(icon);
      expect(size.width, greaterThanOrEqualTo(48), reason: id);
      expect(size.height, greaterThanOrEqualTo(48), reason: id);
      expect(tester.getSemantics(icon).label, isNotEmpty, reason: id);
    }
    expect(_inSheet(find.byTooltip('Animaux')), findsOneWidget);
    expect(_inSheet(find.byTooltip('Boulangerie')), findsOneWidget);
    expect(_inSheet(find.byTooltip('Impôts')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('in English the group titles and the tooltips are English', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Add a transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ New'));
    await tester.pumpAndSettle();

    for (final title in [
      'Daily',
      'Home',
      'Transport',
      'Health and care',
      'Leisure',
      'Family and friends',
      'Money',
      'Other',
    ]) {
      expect(_inSheet(find.text(title)), findsOneWidget, reason: title);
    }
    expect(_inSheet(find.byTooltip('Pets')), findsOneWidget);
    expect(_inSheet(find.byTooltip('Bakery')), findsOneWidget);
    expect(_inSheet(find.byTooltip('Taxes')), findsOneWidget);
  });

  testWidgets('the "animaux" icon, at the bottom of the sheet, is saved and '
      'shown on the Add screen and on the home', (tester) async {
    final db = await pumpApp(tester);
    final before = (await _categories(tester, db)).map((c) => c.id).toSet();
    await _openSheet(tester);

    await _enterName(tester, 'Chiens');
    await _pickIcon(tester, 'animaux');
    await _create(tester);

    final added = (await _categories(
      tester,
      db,
    )).where((c) => !before.contains(c.id)).toList();
    expect(added, hasLength(1));
    expect(added.single.iconId, 'animaux');
    expect(find.byIcon(Icons.pets_rounded), findsWidgets);

    await tester.enterText(find.byKey(const Key('add.amount')), '12');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.byIcon(Icons.pets_rounded), findsWidgets);
  });

  testWidgets('a category with the "animaux" icon shows it in Réglages, and '
      'its edit sheet reopens on that icon', (tester) async {
    final semantics = tester.ensureSemantics();
    final db = await pumpApp(tester);
    await tester.runAsync(
      () => db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: 'cat-pets',
              type: 'expense',
              name: 'Bestioles',
              iconId: 'animaux',
              colorIndex: const Value(2),
            ),
          ),
    );
    await tester.tap(find.byTooltip('Réglages'));
    await _settle(tester);
    expect(find.byIcon(Icons.pets_rounded), findsWidgets);

    await tester.tap(find.byTooltip('Bestioles'));
    await tester.pumpAndSettle();

    expect(_inSheet(find.text('Modifier la catégorie')), findsOneWidget);
    final pets = _inSheet(find.byKey(const Key('category.icon.animaux')));
    await tester.ensureVisible(pets);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(pets), isSemantics(isSelected: true));
    expect(
      tester.getSemantics(
        _inSheet(find.byKey(const Key('category.icon.courses'))),
      ),
      isNot(isSemantics(isSelected: true)),
    );
    semantics.dispose();
  });

  testWidgets('a demo category with a former icon keeps it', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Réglages'));
    await _settle(tester);

    expect(find.byIcon(Icons.shopping_cart_rounded), findsWidgets);
    expect(find.byIcon(Icons.restaurant_rounded), findsWidgets);
  });
}
