import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/black_card.dart';
import '../../../helpers/pump_app.dart';

// November (clock 2026-11-27): Logement 890,00 €, Courses 526,90 €, plus a
// 12,00 € "Cadeaux" expense: total 2 054,57 €, Logement 43 %.
// Contract: the legend (Key('stats.categories.legend')) has, per category, a
// name, a "NN %" and an amount (w600) on one line, % and amounts right-aligned.

Future<void> _pump(WidgetTester tester, {double width = 360}) async {
  tester.view.physicalSize = Size(width, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await DemoData.seed(db);
    // No October operation: no "vs previous month" pill on the legend lines.
    await DriftTransactionRepository(db).delete('tx-19');
    await DriftCategoryRepository(db).upsert(
      const Category(
        id: 'cat-gifts',
        type: CategoryType.expense,
        name: 'Cadeaux',
        iconId: 'dots',
        colorRef: ColorRef.palette(9),
        archived: false,
      ),
    );
    await DriftTransactionRepository(db).add(
      Transaction(
        id: 'nov-gifts',
        accountId: DemoData.currentAccountId,
        date: DateTime(2026, 11, 20),
        amount: const Money(-1200),
        categoryId: 'cat-gifts',
        label: 'Cadeau',
        source: TransactionSource.manual,
      ),
    );
    return db;
  }))!;
  await pumpApp(tester, database: db);
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Catégories'));
  await tester.pumpAndSettle();
}

Finder _inLegend(Finder f) => find.descendant(
  of: find.byKey(const Key('stats.categories.legend')),
  matching: f,
);

Finder _legendText(String exact) => _inLegend(
  find.byWidgetPredicate(
    (w) =>
        w is Text &&
        (w.data ?? '').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ') == exact,
  ),
);

void main() {
  testWidgets('the Catégories tab is a white card titled "Répartition des '
      'dépenses", without a black card', (tester) async {
    await _pump(tester);

    expect(find.text('Répartition des dépenses'), findsOneWidget);
    expect(blackCards(), findsNothing);
  });

  testWidgets('the donut is 150 high and the legend sits below it', (
    tester,
  ) async {
    await _pump(tester);

    final donut = find.byKey(const Key('stats.categories.donut'));
    expect(tester.getSize(donut).height, 150);
    expect(
      tester.getTopLeft(find.byKey(const Key('stats.categories.legend'))).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(donut).dy),
    );
  });

  testWidgets('each legend line holds name, share and amount on one line at '
      '360 dp', (tester) async {
    await _pump(tester);

    for (final (name, share, amount) in [
      ('Logement', '43 %', '890'),
      ('Courses', '26 %', '527'),
    ]) {
      final n = tester.getRect(_legendText(name));
      final s = tester.getRect(_legendText(share));
      final a = tester.getRect(
        _inLegend(find.textContaining(RegExp('^$amount(,\\d\\d)?\\s€\$')))
            .first,
      );
      expect(n.height, lessThan(20), reason: '$name is not wrapped');
      expect(s.center.dy, closeTo(n.center.dy, 4), reason: '$name share');
      expect(a.center.dy, closeTo(n.center.dy, 4), reason: '$name amount');
      expect(n.right, lessThanOrEqualTo(s.left), reason: name);
      expect(s.right, lessThanOrEqualTo(a.left + 0.5), reason: name);
    }
  });

  testWidgets('shares and amounts are right-aligned in their columns', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      tester.getRect(_legendText('43 %')).right,
      closeTo(tester.getRect(_legendText('26 %')).right, 0.5),
    );
    final amounts = _inLegend(find.textContaining(RegExp(r'€$')));
    expect(amounts, findsWidgets);
    final rights = {
      for (final w in amounts.evaluate())
        tester.getRect(find.byWidget(w.widget)).right,
    };
    expect(rights, hasLength(1));
  });

  testWidgets('legend amounts are semi-bold, shares are not', (tester) async {
    await _pump(tester);

    final amount = tester.widget<Text>(
      _inLegend(find.textContaining(RegExp(r'^890(,00)?\s€$'))).first,
    );
    expect(amount.style?.fontWeight?.value, greaterThanOrEqualTo(600));
    final share = tester.widget<Text>(_legendText('43 %'));
    expect(share.style?.fontWeight?.value ?? 400, lessThan(600));
  });

  testWidgets('donut slices and legend dots use each category\'s own colour '
      '(Courses palette 0, Logement palette 1, Cadeaux palette 9)', (
    tester,
  ) async {
    await _pump(tester);
    final p = tester
        .element(find.byKey(const Key('stats.categories.donut')))
        .palette;
    final expected = {
      'Logement': p.resolve(const ColorRef.palette(1)),
      'Courses': p.resolve(const ColorRef.palette(0)),
      'Cadeaux': p.resolve(const ColorRef.palette(9)),
    };

    // Legend lines and donut slices are in the same order.
    final names = [
      for (final t in tester.widgetList<Text>(_inLegend(find.byType(Text))))
        if (expected.containsKey(t.data)) t.data!,
    ];
    final allNames = [
      for (final t in tester.widgetList<Text>(_inLegend(find.byType(Text))))
        t.data ?? '',
    ].where((n) => !n.contains('%') && !n.contains('€')).toList();
    final sections = tester
        .widget<PieChart>(find.byType(PieChart))
        .data
        .sections;
    expect(sections, hasLength(allNames.length));

    for (final name in names) {
      final i = allNames.indexOf(name);
      expect(sections[i].color, expected[name], reason: '$name slice');
      final row = find
          .ancestor(of: _legendText(name), matching: find.byType(Row))
          .first;
      final dots = tester
          .widgetList<Container>(
            find.descendant(of: row, matching: find.byType(Container)),
          )
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.shape == BoxShape.circle)
          .map((d) => d.color);
      expect(dots, [expected[name]], reason: '$name dot');
    }
  });
}
