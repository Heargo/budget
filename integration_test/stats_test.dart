import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistiques › pastille Joint › le total change', (
    tester,
  ) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Évolution'));
    await tester.pumpAndSettle();

    String legend() => [
      for (final w in tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(const Key('chart.legend')),
          matching: find.byType(Text),
        ),
      ))
        w.data ?? '',
    ].join('|').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

    expect(legend(), contains('Ce mois|2 043 €'));

    await tester.tap(find.byKey(const Key('stats.accountChip.acc-joint')));
    await tester.pumpAndSettle();

    expect(legend(), contains('Ce mois|310 €'));
    expect(find.text('Compte joint · nov. 2026'), findsOneWidget);
  });
}
