import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Accueil → vue semaine : le dépensé de la semaine du 23 au 29 '
      'novembre', (tester) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 3200);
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
    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('2 042,57 €'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home.month')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('period.unit.week')));
    await tester.pumpAndSettle();
    final week = find.byKey(const Key('period.item.2026-11-23'));
    expect(week, findsOneWidget);
    await tester.ensureVisible(week);
    await tester.tap(week);
    await tester.pumpAndSettle();

    // 26 Nov. Carrefour City (23,40) + 27 Nov. Boulangerie (4,20).
    expect(find.text('Dépenses de la semaine'), findsOneWidget);
    expect(find.text('117,39 €'), findsWidgets);
    expect(find.text('2 042,57 €'), findsNothing);
    expect(find.text('Prévision fin de mois'), findsNothing);
  });

  testWidgets('Accueil → feuille Période : titre, montants, choisir octobre '
      '2026', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    addTearDown(db.close);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 3200);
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

    await tester.tap(find.byKey(const Key('home.month')));
    await tester.pumpAndSettle();
    expect(find.text('Période affichée'), findsOneWidget);
    expect(find.text('Mois en cours · prévision'), findsOneWidget);
    expect(find.text('2 043 €'), findsOneWidget);
    expect(find.text('960 €'), findsOneWidget);
    expect(find.text('Réel'), findsWidgets);

    await tester.tap(find.byKey(const Key('period.item.2026-10-01')));
    await tester.pumpAndSettle();

    expect(find.text('Période affichée'), findsNothing);
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('960,00 €'), findsWidgets);
    expect(find.text('Prévision fin de mois'), findsNothing);
  });
}
