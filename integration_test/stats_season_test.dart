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

import '../test/helpers/habit_fixtures.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistiques → Saison: disable then re-enable Black Friday', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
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

    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats.tab.season')));
    await tester.pumpAndSettle();

    final sw = find.byKey(
      const Key('stats.season.habit.cat:cat-misc@11.switch'),
    );
    // Habits are sorted by amount: Black Friday may sit below the fold.
    await tester.ensureVisible(sw);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(sw).value, isTrue);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(sw).value, isFalse);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(sw).value, isTrue);
  });

  testWidgets('Statistiques → Saison: the big habits are listed, the small '
      'ones are folded under "N autres habitudes" and can be shown', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    await addSmallHabits(db);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    tester.view.physicalSize = const Size(800, 4000);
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

    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats.tab.season')));
    await tester.pumpAndSettle();

    // The five big habits of the demo, largest first.
    final order = [
      'Vacances d\'hiver',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Black Friday',
      'Anniversaire',
    ];
    final tops = <double>[];
    for (final label in order) {
      await tester.ensureVisible(find.textContaining(label));
      expect(find.textContaining(label), findsOneWidget, reason: label);
      tops.add(tester.getTopLeft(find.textContaining(label)).dy);
    }
    expect(tops, orderedEquals([...tops]..sort()));

    // The two small habits are folded.
    expect(find.textContaining('Fleurs maman'), findsNothing);
    final more = find.byKey(const Key('stats.season.moreHabits'));
    expect(more, findsOneWidget);
    expect(find.text('2 autres habitudes'), findsOneWidget);

    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();

    expect(find.textContaining('Fleurs maman'), findsOneWidget);
    expect(find.textContaining('Timbres fiscaux'), findsOneWidget);
    final sw = find.byKey(
      const Key('stats.season.habit.label:fleurs maman@5.switch'),
    );
    await tester.ensureVisible(sw);
    expect(tester.widget<Switch>(sw).value, isTrue);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(sw).value, isFalse);
  });
}
