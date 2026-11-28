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

  testWidgets('Accueil → + → 12,50 Restaurants → Enregistrer → Accueil', (
    tester,
  ) async {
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
    expect(find.text('Dépenses du mois'), findsOneWidget);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle opération'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('add.amount')), '12,50');
    await tester.pump();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsNothing);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('Accueil → + → clavier : 4,20 € en Courses → total mis à jour', (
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
    expect(find.text('2 042,57 €'), findsOneWidget);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byKey(const Key('add.amount')));
    expect(field.focusNode?.hasFocus, isTrue);

    await tester.enterText(find.byKey(const Key('add.amount')), '4,20');
    await tester.pump();
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsNothing);
    expect(find.text('2 046,77 €'), findsOneWidget);
  });

  testWidgets('Accueil → + → date Hier → 10 € Restaurants → total du mois', (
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
    // U+202F groups thousands, U+00A0 before the euro sign.
    expect(find.text('2\u202f042,57\u00a0€'), findsOneWidget);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add.date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('26'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('add.date')),
        matching: find.text('Hier'),
      ),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('add.amount')), '10');
    await tester.pump();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsNothing);
    expect(find.text('2\u202f052,57\u00a0€'), findsOneWidget);
  });
}
