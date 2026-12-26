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

  testWidgets('Comptes → Ajouter un compte → Livret jeune 500 € → in the '
      'list with total 12 032,72 €', (tester) async {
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
    expect(find.text('Total sur 3 comptes'), findsOneWidget);
    expect(find.text('11 532,72 €'), findsOneWidget);

    await tester.tap(find.text('Ajouter un compte'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom'),
      'Livret jeune',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nom court'),
      'Jeune',
    );
    await tester.ensureVisible(find.byKey(const Key('account.savings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account.savings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, '4 derniers chiffres'),
      '1234',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Solde actuel'),
      '500',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Livret jeune'), findsOneWidget);
    expect(find.text('Total sur 4 comptes'), findsOneWidget);
    expect(find.text('12 032,72 €'), findsOneWidget);
  });

  testWidgets('Comptes → crayon de Compte courant → renommer en Compte perso '
      '→ la carte porte le nouveau nom', (tester) async {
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

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account.edit.acc-current')));
    await tester.pumpAndSettle();
    expect(find.text('Modifier le compte'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Nom'),
      'Compte perso',
    );
    await tester.pump();
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Modifier le compte'), findsNothing);
    expect(find.text('Compte perso'), findsOneWidget);
    expect(find.text('Compte courant'), findsNothing);
  });
}
