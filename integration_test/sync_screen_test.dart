import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';
import '../test/helpers/sync_setup.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro : résoudre les 5 items → Tout est à jour', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = fiveCasesSource();
    final db = await syncedDemoDatabase(source: source);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          bankSourceProvider.overrideWithValue(source),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    expect(find.text('5 à vérifier'), findsOneWidget);

    for (final action in [
      'Ajouter',
      'Corriger à 54,00\u00a0€',
      'Lier',
      'Lier en virement',
      'Payé en espèces',
    ]) {
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }

    expect(find.text('Tout est à jour'), findsOneWidget);
  });

  testWidgets('Synchro : le titre et l\'en-tête Open banking', (tester) async {
    tester.view.physicalSize = const Size(390, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final source = fiveCasesSource();
    final db = await syncedDemoDatabase(source: source);
    addTearDown(db.close);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          bankSourceProvider.overrideWithValue(source),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();

    expect(find.text('Régularisation'), findsOneWidget);
    expect(tester.getSize(find.text('Régularisation')).height, lessThan(50));
    expect(find.byKey(const Key('sync.back')), findsOneWidget);
    expect(find.text('Open banking · 3 comptes'), findsOneWidget);
    expect(find.text("Dernière synchro aujourd'hui 10:00"), findsOneWidget);
  });
}
