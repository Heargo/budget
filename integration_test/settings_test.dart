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

  testWidgets('Réglages → Océan → retour à l\'accueil : le fond a changé', (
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
    Color background() => tester
        .widget<ColoredBox>(find.byKey(const Key('app.background')))
        .color;
    expect(background(), const Color(0xFFF4F3F7));

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    expect(find.text('Dépenses · 8'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.palette.ocean')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(background(), const Color(0xFFF3F5F7));
  });
}
