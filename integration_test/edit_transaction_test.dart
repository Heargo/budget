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

  testWidgets('Accueil → Boulangerie → 4,20 devient 5,00 → Enregistrer → '
      'total mis à jour', (tester) async {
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

    await tester.tap(find.text('Boulangerie'));
    await tester.pumpAndSettle();
    expect(find.text("Modifier l'opération"), findsOneWidget);
    expect(find.text('−4,20 €'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Effacer'));
      await tester.pump();
    }
    for (final key in ['5', ',', '0', '0']) {
      await tester.tap(find.text(key));
      await tester.pump();
    }
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text("Modifier l'opération"), findsNothing);
    expect(find.text('2 043,37 €'), findsOneWidget);
    expect(find.text('2 042,57 €'), findsNothing);
  });
}
