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

  testWidgets('Comptes → + Ajouter un paiement programmé → Abonnements 9,99 '
      '(Chaque mois) → in the list, next on 27 déc.', (tester) async {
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

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    expect(find.text('Programmés · Compte courant'), findsOneWidget);
    final add = find.text('+ Ajouter un paiement programmé');
    await tester.ensureVisible(add);
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(find.textContaining('Chaque mois'), findsOneWidget);
    await tester.tap(find.text('Abonnements'));
    await tester.pumpAndSettle();
    for (final key in '9,99'.split('')) {
      await tester.tap(find.text(key));
      await tester.pump();
    }
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Programmés · Compte courant'), findsOneWidget);
    final added = find.text('Abonnements');
    await tester.ensureVisible(added);
    await tester.pumpAndSettle();
    expect(added, findsOneWidget);
    expect(find.text('27'), findsOneWidget);
  });
}
