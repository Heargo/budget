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

  testWidgets(
    'Statistiques → Saison: delete Black Friday, undo from the top toast',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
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

      expect(find.textContaining('Black Friday'), findsOneWidget);
      final trash = find.byKey(const Key('habit.cat:cat-misc@11.delete'));
      await tester.ensureVisible(trash);
      await tester.tap(trash);
      await tester.pumpAndSettle();
      expect(find.text('Supprimer cette habitude ?'), findsOneWidget);
      await tester.tap(find.text('Supprimer'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Black Friday'), findsNothing);
      final toast = find.byKey(const Key('toast'));
      expect(
        find.descendant(of: toast, matching: find.text('Habitude supprimée')),
        findsOneWidget,
      );
      expect(tester.getTopLeft(toast).dy, lessThan(100));
      final deletedRow = find.byKey(const Key('stats.season.deletedHabits'));
      await tester.ensureVisible(deletedRow);
      expect(find.text('1 habitude supprimée'), findsOneWidget);

      await tester.tap(find.byKey(const Key('toast.action')));
      await tester.pumpAndSettle();

      expect(toast, findsNothing);
      final sw = find.byKey(
        const Key('stats.season.habit.cat:cat-misc@11.switch'),
      );
      await tester.ensureVisible(sw);
      expect(tester.widget<Switch>(sw).value, isTrue);
      expect(find.byKey(const Key('stats.season.deletedHabits')), findsNothing);
    },
  );
}
