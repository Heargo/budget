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
}
