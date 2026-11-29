import 'package:budget/ui/widgets/dark_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Demo data (no history), clock on 2026-11-27, current account: low
// 2 094,42 € on 30 Nov, 3 022,95 € in 30 days.

Future<void> _openCard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

Finder _legendText(String text) => find.descendant(
  of: find.byKey(const Key('chart.legend')),
  matching: find.text(text),
);

void main() {
  testWidgets('the forecast card is not a dark card', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    final title = find.text('Solde prévu · Compte courant');
    expect(title, findsOneWidget);
    expect(
      find.ancestor(of: title, matching: find.byType(DarkCard)),
      findsNothing,
    );
  });

  testWidgets('the card says "30 jours" next to its title', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.text('30 jours'), findsOneWidget);
  });

  testWidgets('the legend names the four marks of the curve', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.byKey(const Key('chart.legend')), findsOneWidget);
    for (final t in ['Solde prévu', 'Rentrée', 'Prélèvement', 'Point bas']) {
      expect(_legendText(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('the legend is read as a list of "label" entries', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.bySemanticsLabel('Rentrée'), findsOneWidget);
    expect(find.bySemanticsLabel('Prélèvement'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no "Point bas" text or low amount sits on the curve', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.byKey(const Key('balance.lowLabel')), findsNothing);
    // The legend entry and the tile are the only "Point bas" texts.
    expect(find.text('Point bas'), findsOneWidget);
    expect(find.textContaining('Point bas · '), findsOneWidget);
  });

  testWidgets('the tiles "Dans 30 jours" and "Point bas · 30 nov." stay', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.text('Dans 30 jours'), findsOneWidget);
    expect(find.text('Point bas · 30 nov.'), findsOneWidget);
    expect(find.text('2 094,42 €'), findsOneWidget);
    expect(find.text('3 022,95 €'), findsOneWidget);
  });
}
