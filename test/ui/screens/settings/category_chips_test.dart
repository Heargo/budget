import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

// (id, name, index of the tone in the pastel palette)
const _expenses = [
  ('cat-groceries', 'Courses', 0),
  ('cat-housing', 'Logement', 1),
  ('cat-transport', 'Transport', 2),
  ('cat-restaurants', 'Restaurants', 3),
  ('cat-leisure', 'Loisirs', 4),
  ('cat-subscriptions', 'Abonnements', 5),
  ('cat-health', 'Santé', 6),
  ('cat-misc', 'Divers', 7),
];
const _incomes = [
  ('cat-salary', 'Salaire', 0),
  ('cat-refund', 'Remboursement', 1),
  ('cat-other-income', 'Autre revenu', 2),
];

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Finder _chip(String id) => find.byKey(Key('settings.category.$id'));

/// Colours painted by [root] itself or its descendants.
Set<Color> _fills(WidgetTester tester, Finder root) {
  final colors = <Color>{};
  final finders = [
    find.descendant(
      of: root,
      matching: find.byType(DecoratedBox),
      matchRoot: true,
    ),
    find.descendant(of: root, matching: find.byType(Material), matchRoot: true),
    find.descendant(
      of: root,
      matching: find.byType(ColoredBox),
      matchRoot: true,
    ),
  ];
  for (final w in tester.widgetList(finders[0])) {
    final d = (w as DecoratedBox).decoration;
    if (d is BoxDecoration && d.color != null) colors.add(d.color!);
  }
  for (final w in tester.widgetList<Material>(finders[1])) {
    if (w.color != null) colors.add(w.color!);
  }
  for (final w in tester.widgetList<ColoredBox>(finders[2])) {
    colors.add(w.color);
  }
  return colors;
}

/// Border colours painted by [root] itself or its descendants.
Set<Color> _borders(WidgetTester tester, Finder root) {
  final colors = <Color>{};
  final boxes = find.descendant(
    of: root,
    matching: find.byType(DecoratedBox),
    matchRoot: true,
  );
  for (final w in tester.widgetList(boxes)) {
    final d = (w as DecoratedBox).decoration;
    if (d is BoxDecoration && d.border is Border) {
      colors.add((d.border! as Border).top.color);
    }
  }
  final materials = find.descendant(
    of: root,
    matching: find.byType(Material),
    matchRoot: true,
  );
  for (final w in tester.widgetList<Material>(materials)) {
    final shape = w.shape;
    if (shape is OutlinedBorder) colors.add(shape.side.color);
    if (shape is RoundedRectangleBorder) colors.add(shape.side.color);
  }
  return colors;
}

/// The white rounded card (radius 24) that contains [inner].
Widget _cardOf(WidgetTester tester, Finder inner) {
  final cards = find.ancestor(
    of: inner,
    matching: find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).borderRadius ==
              BorderRadius.circular(24),
    ),
  );
  expect(cards, findsWidgets);
  return tester.widget(cards.first);
}

void main() {
  testWidgets('Réglages at 390 dp: all 8 expense and 3 income categories are '
      'chips in a Wrap, no horizontal scroll', (tester) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    for (final (id, name, _) in [..._expenses, ..._incomes]) {
      final chip = _chip(id);
      await tester.ensureVisible(chip);
      expect(chip, findsOneWidget, reason: id);
      expect(
        find.descendant(of: chip, matching: find.text(name)),
        findsOneWidget,
        reason: name,
      );
      expect(
        find.descendant(of: chip, matching: find.byType(Icon)),
        findsOneWidget,
        reason: '$name icon',
      );
      final rect = tester.getRect(chip);
      expect(rect.left, greaterThanOrEqualTo(0), reason: name);
      expect(rect.right, lessThanOrEqualTo(390), reason: name);
      expect(
        find.ancestor(of: chip, matching: find.byType(Wrap)),
        findsWidgets,
        reason: '$name in a Wrap',
      );
      expect(
        find.ancestor(
          of: chip,
          matching: find.byWidgetPredicate(
            (w) =>
                w is SingleChildScrollView &&
                w.scrollDirection == Axis.horizontal,
          ),
        ),
        findsNothing,
        reason: '$name not in a horizontal scroll',
      );
    }
  });

  testWidgets('a chip is 32 dp high, tinted with its category tone', (
    tester,
  ) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    final tones = Palettes.pastel.categoryColors;
    for (final (id, name, tone) in [..._expenses, ..._incomes]) {
      await tester.ensureVisible(_chip(id));
      expect(tester.getSize(_chip(id)).height, 32, reason: name);
      expect(_fills(tester, _chip(id)), contains(tones[tone]), reason: name);
    }
  });

  testWidgets('one Catégories card holds both groups, headed '
      '« Dépenses · 8 » and « Revenus · 3 »', (tester) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Dépenses · 8'), findsOneWidget);
    expect(find.text('Revenus · 3'), findsOneWidget);
    final expense = find.byKey(const Key('settings.addCategory.expense'));
    final income = find.byKey(const Key('settings.addCategory.income'));
    await tester.ensureVisible(income);
    expect(
      identical(_cardOf(tester, expense), _cardOf(tester, income)),
      isTrue,
    );
    expect(
      identical(_cardOf(tester, expense), _cardOf(tester, _chip('cat-salary'))),
      isTrue,
    );
    expect(
      identical(
        _cardOf(tester, expense),
        _cardOf(tester, _chip('cat-groceries')),
      ),
      isTrue,
    );
  });

  testWidgets('« + Ajouter » is a 32 dp pill on the soft tone, with no « + » '
      'chip at the end of the lists', (tester) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    for (final type in ['expense', 'income']) {
      final add = find.byKey(Key('settings.addCategory.$type'));
      await tester.ensureVisible(add);
      expect(
        find.descendant(of: add, matching: find.text('+ Ajouter')),
        findsOneWidget,
      );
      expect(tester.getSize(add).height, 32, reason: type);
      expect(_fills(tester, add), contains(Palettes.pastel.soft), reason: type);
    }
    expect(find.text('+'), findsNothing);
    expect(find.text('+ Ajouter'), findsNWidgets(2));
  });

  testWidgets('« Réorganiser » is a 32 dp transparent pill outlined #D5D5DB, '
      'left of « + Ajouter »', (tester) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    for (final type in ['expense', 'income']) {
      final reorder = find.byKey(Key('settings.reorder.$type'));
      final add = find.byKey(Key('settings.addCategory.$type'));
      await tester.ensureVisible(reorder);
      expect(
        find.descendant(of: reorder, matching: find.text('Réorganiser')),
        findsOneWidget,
      );
      expect(tester.getSize(reorder).height, 32, reason: type);
      expect(
        _borders(tester, reorder),
        contains(const Color(0xFFD5D5DB)),
        reason: type,
      );
      expect(
        _fills(tester, reorder).where((c) => c.a > 0),
        isEmpty,
        reason: '$type background transparent',
      );
      expect(
        tester.getRect(reorder).right,
        lessThanOrEqualTo(tester.getRect(add).left),
        reason: type,
      );
    }
  });

  testWidgets('Réorganiser still opens the reorder list of its type', (
    tester,
  ) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('settings.reorder.income')));
    await tester.pumpAndSettle();

    expect(find.byType(ReorderableListView), findsOneWidget);
    expect(find.text('Terminé'), findsOneWidget);
  });

  testWidgets('touching a chip opens that category for editing', (
    tester,
  ) async {
    _phone(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    await tester.ensureVisible(_chip('cat-health'));
    await tester.tap(_chip('cat-health'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Santé'),
      ),
      findsOneWidget,
    );
    expect(find.text('Enregistrer'), findsOneWidget);
  });

  testWidgets('an archived category has no chip', (tester) async {
    _phone(tester);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => (db.update(db.categories)..where((c) => c.id.equals('cat-misc')))
          .write(const CategoriesCompanion(archived: Value(true))),
    );
    await pumpApp(tester, database: db);
    await _openSettings(tester);

    expect(_chip('cat-misc'), findsNothing);
    expect(_chip('cat-health'), findsOneWidget);
    expect(find.text('Dépenses · 7'), findsOneWidget);
  });

  testWidgets('Budget mensuel sits in Comptes et budget with the total of the '
      'account budgets and the unallocated part', (tester) async {
    _phone(tester);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(() async {
      await setAccountBudget(db, DemoData.currentAccountId, 200000);
      await setAccountBudget(db, DemoData.jointAccountId, 60000);
    });
    await pumpApp(tester, database: db);
    await _openSettings(tester);

    final row = find.byKey(const Key('settings.budget'));
    await tester.ensureVisible(row);
    expect(
      find.descendant(of: row, matching: find.text('Budget mensuel')),
      findsOneWidget,
    );
    // U+00A0 before the euro sign.
    expect(
      find.descendant(
        of: row,
        matching: find.text(
          '2\u202f600\u00a0€ / mois · 150\u00a0€ non répartis',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Répartition du budget'), findsNothing);

    final title = tester.getTopLeft(find.text('Comptes et budget')).dy;
    final filter = tester.getTopLeft(
      find.byKey(const Key('settings.homeFilter')),
    );
    final sync = tester.getTopLeft(find.text('Synchronisation')).dy;
    final y = tester.getTopLeft(row).dy;
    expect(y, greaterThan(title));
    expect(y, greaterThan(filter.dy));
    expect(y, lessThan(sync));
  });
}
