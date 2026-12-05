import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

/// Demo data plus history: Aug-Oct 2026 average 110 666,67 €, Nov 2025 up to
/// the 27th 935 €.
Future<AppDatabase> _historyDatabase(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

Future<void> _openEvolution(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Évolution'));
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
  );
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|');
}

/// The texts of the chart legend, joined with `|`, plain spaces.
String _legend(WidgetTester tester) =>
    _text(tester, 'chart.legend').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

/// Mounts the app on the history database; unmounts it on teardown so a
/// failing test does not hang on the open database streams.
Future<void> _pump(WidgetTester tester) async {
  await pumpApp(tester, database: await _historyDatabase(tester));
  addTearDown(() => tester.pumpWidget(const SizedBox()));
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('Accueil → Statistiques → Évolution shows "Cumul des '
      'dépenses" with the spent amount', (tester) async {
    _tall(tester);
    await _pump(tester);
    await _openEvolution(tester);

    expect(find.text('Cumul des dépenses'), findsOneWidget);
    expect(_legend(tester), contains('Ce mois|2 043 €'));
  });

  testWidgets('the tiles show signed percentages vs the 3-month average and '
      'vs November 2025', (tester) async {
    _tall(tester);
    await _pump(tester);
    await _openEvolution(tester);

    expect(find.text('vs moyenne 3 mois'), findsOneWidget);
    expect(find.text('vs novembre 2025'), findsOneWidget);
    expect(_text(tester, 'stats.vsAverage'), matches(RegExp(r'\+86\s?%')));
    expect(_text(tester, 'stats.vsLastYear'), matches(RegExp(r'\+118\s?%')));
  });

  testWidgets('"Dépenses par jour" has 7 bars, 21 to 27 Nov', (tester) async {
    _tall(tester);
    await _pump(tester);
    await _openEvolution(tester);

    expect(find.text('Dépenses par jour'), findsOneWidget);
    for (var d = 21; d <= 27; d++) {
      expect(find.byKey(Key('stats.dayBar.2026-11-$d')), findsOneWidget);
    }
    expect(find.byKey(const Key('stats.dayBar.2026-11-20')), findsNothing);
    expect(
      tester
          .getSemantics(find.byKey(const Key('stats.dayBar.2026-11-26')))
          .label,
      contains('68,40 €'),
    );
    expect(
      tester
          .getSemantics(find.byKey(const Key('stats.dayBar.2026-11-25')))
          .label,
      contains('23,79 €'),
    );
  });

  testWidgets('the account chosen on the home screen is active on arrival', (
    tester,
  ) async {
    _tall(tester);
    await _pump(tester);
    await tester.tap(find.text('Courant'));
    await tester.pumpAndSettle();

    await _openEvolution(tester);

    expect(_legend(tester), contains('Ce mois|1 732 €'));
    expect(_legend(tester), isNot(contains('2 043 €')));
    expect(_text(tester, 'stats.vsAverage'), matches(RegExp(r'\+58\s?%')));
    expect(_text(tester, 'stats.vsLastYear'), matches(RegExp(r'\+85\s?%')));
  });
}
