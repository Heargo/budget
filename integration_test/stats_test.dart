import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';
import '../test/helpers/savings_fixtures.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistiques › filtre › Joint › le total change', (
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

    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats.tab.evolution')));
    await tester.pumpAndSettle();

    String legend() => [
      for (final w in tester.widgetList<Text>(
        find.descendant(
          of: find.byKey(const Key('chart.legend')),
          matching: find.byType(Text),
        ),
      ))
        w.data ?? '',
    ].join('|').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

    expect(legend(), contains('Ce mois|2 043 €'));

    await tester.tap(find.byKey(const Key('stats.filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats.filter.account.acc-joint')));
    await tester.pumpAndSettle();

    expect(legend(), contains('Ce mois|310 €'));
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Compte joint'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'Statistiques › Évolution › toucher le graphique ouvre la bulle',
    (tester) async {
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
      await tester.tap(find.byTooltip('Statistiques'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stats.tab.evolution')));
      await tester.pumpAndSettle();

      final chart = find.byKey(const Key('stats.evolution.chart'));
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('stats.evolution.tip')), findsNothing);

      final r = tester.getRect(chart);
      await tester.tapAt(Offset(r.left + 48 + (r.width - 48) / 2, r.center.dy));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stats.evolution.tip')), findsOneWidget);
    },
  );

  testWidgets(
    'Statistiques › Épargne s\'ouvre sur Comptes d\'épargne › Par année : '
    'les barres et le détail s\'affichent',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedSavingsHistory(db);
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
      await tester.tap(find.byTooltip('Statistiques'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('stats.tab.savings')));
      await tester.pumpAndSettle();

      Future<void> press(String key) async {
        final f = find.byKey(Key(key));
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.filter')),
          matching: find.text('Comptes d\'épargne'),
        ),
        findsOneWidget,
      );
      expect(find.text('Versé sur l\'épargne'), findsOneWidget);
      await press('stats.savings.unit.year');

      for (var i = 0; i < 3; i++) {
        final bar = find.byKey(Key('stats.savings.bar.$i'));
        await tester.ensureVisible(bar);
        expect(bar, findsOneWidget, reason: '$i');
      }
      await press('stats.savings.bar.1');

      final detail = find
          .descendant(
            of: find.byKey(const Key('stats.savings.detail')),
            matching: find.byType(Text),
          )
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .join('|')
          .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
      expect(
        detail,
        '2025|Versements|+300 €|Retraits|0 €|Intérêts|+142 €|'
        'Variation|+442 €',
      );
    },
  );
}
