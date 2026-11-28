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

  testWidgets('Ajout → date le mois prochain → Programmer → Comptes → Tout '
      'voir : la dépense apparaît, fréquence une fois', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add.date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add.amount')), '120');
    await tester.pump();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    expect(find.text('Programmer'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pumpAndSettle();
    expect(find.text('Programmé pour le 15 déc.'), findsOneWidget);

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    final all = find.byKey(const Key('scheduled.all'));
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();

    expect(find.text('Restaurants'), findsWidgets);
    expect(find.text('Prélèvement · une fois'), findsOneWidget);
    expect(find.text('−120,00 €'), findsOneWidget);
  });
}
