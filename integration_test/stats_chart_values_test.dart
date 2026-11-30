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

  testWidgets('Statistiques → Évolution shows the chart legend', (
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
    await tester.tap(find.byKey(const Key('stats.tab.evolution')));
    await tester.pumpAndSettle();

    final legend = find.byKey(const Key('chart.legend'));
    expect(legend, findsOneWidget);
    final texts = find.descendant(
      of: legend,
      matching: find.byType(Text),
      matchRoot: true,
    );
    final shown = [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
        .join('|')
        .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
    expect(shown, contains('Ce mois|2 043 €'));
    expect(shown, contains('Budget'));
  });
}
