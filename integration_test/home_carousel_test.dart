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

  testWidgets('Accueil : le solde en gros, glisser vers Par catégorie, '
      'Tout voir ouvre Statistiques › Catégories', (tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount the app before the database closes (tear-downs run in reverse).
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 3200);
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

    expect(find.text('Reste sur les comptes'), findsOneWidget);
    expect(find.text('11 532,72 €'), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsNothing);

    await tester.drag(
      find.byKey(const Key('home.carousel')),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Par catégorie'), findsOneWidget);
    expect(find.text('Logement'), findsOneWidget);

    await tester.tap(find.text('Tout voir'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('stats.categories.row.cat-housing')),
      findsOneWidget,
    );
  });
}
