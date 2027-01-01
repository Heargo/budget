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

  testWidgets('Statistiques → Tendance shows the forecast explanation', (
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
    // The last tab of the bar may be off the 640 px Xvfb screen.
    await tester.ensureVisible(find.byKey(const Key('stats.tab.trend')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stats.tab.trend')));
    await tester.pumpAndSettle();

    expect(find.text('Comment est calculée la prévision ?'), findsOneWidget);
  });
}
