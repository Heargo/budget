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
    expect(find.text('310,30 €'), findsOneWidget);
    expect(find.text('2 042,57 €'), findsNothing);

    await tester.tap(find.text('Tous les comptes'));
    await tester.pumpAndSettle();
    expect(find.text('2 042,57 €'), findsOneWidget);
    expect(find.text('310,30 €'), findsNothing);
  });
}
