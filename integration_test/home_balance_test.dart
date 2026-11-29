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

  testWidgets('Accueil : le solde est masqué, le toucher l\'affiche', (
    tester,
  ) async {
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

    final tile = find.byKey(const Key('home.balance'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(find.text('Solde des comptes'), findsOneWidget);
    expect(find.textContaining('••••'), findsOneWidget);
    expect(find.text('11\u202f532,72\u00a0€'), findsNothing);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text('11\u202f532,72\u00a0€'), findsOneWidget);
    expect(find.textContaining('••••'), findsNothing);
  });
}
