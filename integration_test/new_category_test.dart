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

  testWidgets('Ajout → + Nouvelle → Vacances → 40 € dans Vacances → '
      'Accueil', (tester) async {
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
    await tester.tap(find.text('+ Nouvelle'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle catégorie'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Vacances');
    await tester.pump();
    final twelfth = find.byTooltip('Couleur 12');
    await tester.ensureVisible(twelfth);
    await tester.pumpAndSettle();
    await tester.tap(twelfth);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Budget mensuel'),
      '150,5',
    );
    await tester.pump();
    await tester.tap(find.text('Créer la catégorie'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle catégorie'), findsNothing);

    await tester.enterText(find.byKey(const Key('add.amount')), '40');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsNothing);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    final saved = await db.select(db.transactions).get();
    final category = await (db.select(
      db.categories,
    )..where((c) => c.name.equals('Vacances'))).getSingle();
    expect(category.colorIndex, 11);
    expect(
      saved.where((t) => t.categoryId == category.id && t.amount == -4000),
      hasLength(1),
    );
  });

  testWidgets('Ajout → + Nouvelle → icône Animaux (groupe du bas) → Chiens → '
      'Réglages', (tester) async {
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
    await tester.tap(find.text('+ Nouvelle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Chiens');
    await tester.pump();

    // The icon sits in a group at the bottom of the sheet: scroll to it.
    final animaux = find.byKey(const Key('category.icon.animaux'));
    await tester.ensureVisible(animaux);
    await tester.pumpAndSettle();
    await tester.tap(animaux);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer la catégorie'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvelle catégorie'), findsNothing);

    final category = await (db.select(
      db.categories,
    )..where((c) => c.name.equals('Chiens'))).getSingle();
    expect(category.iconId, 'animaux');

    await tester.enterText(find.byKey(const Key('add.amount')), '12');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.pets_rounded), findsWidgets);
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chiens'), findsOneWidget);
    expect(find.byIcon(Icons.pets_rounded), findsWidgets);
  });
}
