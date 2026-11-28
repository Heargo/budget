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

  testWidgets('Accueil → Statistiques → Comptes → Synchro → Accueil', (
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
    expect(find.text('Dépenses du mois'), findsOneWidget);

    const steps = [
      ('Statistiques', 'Statistiques'),
      ('Comptes', 'Mes comptes'),
      ('Synchro', 'Régularisation'),
      ('Accueil', 'Dépenses du mois'),
    ];
    for (final (tooltip, title) in steps) {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: 'after "$tooltip"');
    }
  });

  testWidgets('Comptes → bouton Retour → Accueil', (tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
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

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    expect(find.text('Mes comptes'), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses du mois'), findsOneWidget);
  });
}
