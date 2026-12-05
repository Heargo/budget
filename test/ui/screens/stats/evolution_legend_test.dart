import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/black_card.dart';
import '../../../helpers/pump_app.dart';

// The demo without its Salle de sport of 31 Oct has no history (clock on 2026-11-27): spent 2 042,57 €, budget
// 2 450 €; no 3-month average and no November 2025.

Future<void> _openEvolution(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    database: await tester.runAsync(demoDatabaseWithoutHistory),
  );
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Évolution'));
  await tester.pumpAndSettle();
}

String _legend(WidgetTester tester) {
  final texts = find.descendant(
    of: find.byKey(const Key('chart.legend')),
    matching: find.byType(Text),
    matchRoot: true,
  );
  expect(texts, findsWidgets);
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|')
      .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
}

void main() {
  testWidgets('the Evolution tab has no black card', (tester) async {
    await _openEvolution(tester);

    expect(find.text('Cumul des dépenses'), findsOneWidget);
    expect(blackCards(), findsNothing);
  });

  testWidgets('without history the legend only has this month, the '
      'projection and the budget', (tester) async {
    await _openEvolution(tester);

    final legend = _legend(tester);
    expect(legend, contains('Ce mois|2 043 €'));
    expect(legend, contains('Projection'));
    expect(legend, contains('Budget|2 450 €'));
    expect(legend, isNot(contains('Moy. 3 mois')));
    expect(legend, isNot(contains('Nov. 2025')));
  });

  testWidgets(
    '"Dépenses par jour" shows a value above bars with spending only',
    (tester) async {
      await _openEvolution(tester);

      expect(find.text('Dépenses par jour'), findsOneWidget);
      expect(
        find.byKey(const Key('stats.dayBar.2026-11-27.value')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('stats.dayBar.2026-11-24.value')),
        findsNothing,
      );
    },
  );
}
