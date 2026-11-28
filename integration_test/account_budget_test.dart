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

  testWidgets('Comptes → crayon de Compte courant → budget 2 000 € → écran '
      'Budget : Dépassement de 450 €', (tester) async {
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
    await tester.tap(find.byKey(const Key('account.edit.acc-current')));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, 'Budget mensuel');
    await tester.ensureVisible(field);
    await tester.enterText(field, '2000');
    await tester.pump();
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('accounts.budget')));
    await tester.tap(find.byKey(const Key('accounts.budget')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('budget.summary')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('Dépassement de 450 €'),
      ),
      findsOneWidget,
    );
  });
}
