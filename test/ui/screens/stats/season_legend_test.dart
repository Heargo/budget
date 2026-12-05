import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/black_card.dart';
import '../../../helpers/pump_app.dart';

// Demo history, clock on 2026-11-27: coefficients Jan 0,99, Feb 0,72,
// Mar 0,94, Apr 0,96, May 0,97, Jun 1,01, Jul 1,21, Aug 1,27, Sep 1,07,
// Oct 0,95, Nov 1,00, Dec 0,88. Forecast months: November and December.
// Marked gaps (>= 1,15 or <= 0,95): Feb, Mar, Jul, Aug (and Oct 0,95).
// Contract: Key('stats.season.bar.<m>') always exists with history;
// Key('stats.season.bar.<m>.value') exists only for a number shown.
// Without history (all coefficients 1,00): no bars, a message containing
// "Pas encore assez d'historique".

Future<void> _pump(WidgetTester tester, {bool history = true}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (history) {
    final db = (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;
    await pumpApp(tester, database: db);
  } else {
    await pumpApp(
      tester,
      database: await tester.runAsync(demoDatabaseWithoutHistory),
    );
  }
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Saison'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Season chart is on a light card titled with the years', (
    tester,
  ) async {
    await _pump(tester);

    expect(blackCards(), findsNothing);
    expect(find.textContaining(RegExp(r'^Saisonnalité · 20\d\d')), findsOne);
  });

  testWidgets('only forecast months and marked gaps carry a number', (
    tester,
  ) async {
    await _pump(tester);

    for (final m in [2, 3, 7, 8, 11, 12]) {
      expect(
        find.byKey(Key('stats.season.bar.$m.value')),
        findsOneWidget,
        reason: 'month $m is shown',
      );
    }
    for (final m in [1, 4, 5, 6, 9]) {
      expect(find.byKey(Key('stats.season.bar.$m')), findsOneWidget);
      expect(
        find.byKey(Key('stats.season.bar.$m.value')),
        findsNothing,
        reason: 'month $m is hidden',
      );
    }
  });

  testWidgets('every number of the chart is at least 10 pt', (tester) async {
    await _pump(tester);

    for (final m in [2, 3, 7, 8, 11, 12]) {
      final t = tester.widget<Text>(
        find.byKey(Key('stats.season.bar.$m.value')),
      );
      expect(t.style?.fontSize, greaterThanOrEqualTo(10), reason: 'm=$m');
    }
  });

  testWidgets('the legend names the 3 marks', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final legend = find.byKey(const Key('chart.legend'));
    expect(legend, findsOneWidget);
    for (final label in ['Mois prévus', 'Autres mois', 'Mois moyen (×1,00)']) {
      expect(
        find.descendant(of: legend, matching: find.text(label)),
        findsOneWidget,
        reason: label,
      );
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    handle.dispose();
  });

  testWidgets('the explanation text of the mockup is shown', (tester) async {
    await _pump(tester);

    expect(
      find.textContaining(
        'Chiffres affichés pour les mois prévus et les écarts marqués',
      ),
      findsOneWidget,
    );
  });

  testWidgets('without history a message replaces the bars', (tester) async {
    await _pump(tester, history: false);

    expect(find.textContaining('Pas encore assez d\'historique'), findsOne);
    expect(find.byKey(const Key('stats.season.bar.1')), findsNothing);
    expect(find.byKey(const Key('stats.season.bar.11.value')), findsNothing);
  });
}
