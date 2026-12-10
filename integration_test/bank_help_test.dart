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

  testWidgets('Réglages → aide bancaire → six étapes cochées → Terminé', (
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

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.bankHelp')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.bankHelp')));
    await tester.pumpAndSettle();
    expect(find.text('0 / 6 étapes'), findsOneWidget);

    for (var n = 1; n <= 6; n++) {
      final done = find.byKey(Key('bankHelp.step.$n.done'));
      await tester.ensureVisible(done);
      await tester.pumpAndSettle();
      await tester.tap(done);
      await tester.pumpAndSettle();
    }

    expect(find.text('Terminé'), findsOneWidget);
  });
}
