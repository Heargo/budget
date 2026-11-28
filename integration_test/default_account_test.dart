import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → compte par défaut Joint → Ajout : la dépense est '
      'sur Compte joint', (tester) async {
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

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('settings.defaultAccount'));
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Compte joint'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    expect(find.text('Compte joint'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('add.amount')), '12,50');
    await tester.pump();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final rows = await db.select(db.transactions).get();
    final created = rows.where((t) => t.amount == -1250).toList();
    expect(created, hasLength(1));
    expect(created.single.accountId, DemoData.jointAccountId);
  });
}
