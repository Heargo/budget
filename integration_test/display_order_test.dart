import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';
import '../test/helpers/reorder_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> start(WidgetTester tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 3000);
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
  }

  testWidgets('Comptes → Réorganiser : Livret A en premier → l\'accueil '
      'montre la pastille Livret avant Courant', (tester) async {
    await start(tester);

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    final reorder = find.byKey(const Key('accounts.reorder'));
    await tester.ensureVisible(reorder);
    await tester.pumpAndSettle();
    await tester.tap(reorder);
    await tester.pumpAndSettle();
    await dragHandleOnto(
      tester,
      DemoData.savingsAccountId,
      DemoData.currentAccountId,
    );
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    expect(
      onScreenOrderHorizontal(tester, [
        'Tous les comptes',
        'Courant',
        'Joint',
        'Livret',
      ]),
      ['Tous les comptes', 'Livret', 'Courant', 'Joint'],
    );
  });

  testWidgets('Réglages → Réorganiser les dépenses : Restaurants en premier '
      '→ la grille de l\'Ajout le montre en premier', (tester) async {
    await start(tester);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    final firstSlot = tester.getCenter(find.text('Courses'));
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    final reorder = find.byKey(const Key('settings.reorder.expense'));
    await tester.ensureVisible(reorder);
    await tester.pumpAndSettle();
    await tester.tap(reorder);
    await tester.pumpAndSettle();
    await dragHandleOnto(tester, 'cat-restaurants', 'cat-groceries');
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('Restaurants')), firstSlot);
  });
}
