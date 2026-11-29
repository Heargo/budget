import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistiques → Catégories, Saison, Tendance: each chart shows '
      'its legend', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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

    await tester.tap(find.text('Catégories'));
    await tester.pumpAndSettle();
    expect(find.text('Répartition des dépenses'), findsOneWidget);
    expect(find.byKey(const Key('stats.categories.legend')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.categories.legend')),
        matching: find.text('Logement'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Saison'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chart.legend')), findsOneWidget);
    expect(find.text('Mois prévus'), findsOneWidget);
    expect(find.text('Autres mois'), findsOneWidget);
    expect(find.text('Mois moyen (×1,00)'), findsOneWidget);

    await tester.tap(find.text('Tendance'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('chart.legend')), findsOneWidget);
    expect(find.text('Réel'), findsOneWidget);
    expect(find.text('Prévu d\'ici fin nov.'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
  });
}
