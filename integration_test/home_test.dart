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

  testWidgets('Accueil → filtre Joint → filtre Tous : le total change puis '
      'revient', (tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount the app before the database closes (tear-downs run in reverse),
    // or a failing test hangs on open Drift streams.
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
    expect(find.text('2 042,57 €'), findsOneWidget);

    await tester.tap(find.text('Joint'));
    await tester.pumpAndSettle();
    // Spent this month (32 px) and forecast (21 px) both show it here.
    expect(find.text('310,30 €'), findsWidgets);
    expect(find.text('2 042,57 €'), findsNothing);

    await tester.tap(find.text('Tous les comptes'));
    await tester.pumpAndSettle();
    expect(find.text('2 042,57 €'), findsOneWidget);
    expect(find.text('310,30 €'), findsNothing);
  });

  testWidgets('Accueil → mois précédent : le réel d\'octobre, sans prévision', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    addTearDown(db.close);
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
    // The forecast over the demo history is computed asynchronously: give it
    // real time before checking, as the other history-based E2E tests do.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prévision fin de mois'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home.month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('period.item.2026-10-01')));
    await tester.pumpAndSettle();

    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('Dépensé en octobre'), findsOneWidget);
    expect(find.text('960,00 €'), findsWidgets);
    expect(find.text('Dépenses 2026-10 #3'), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsNothing);
  });
}
