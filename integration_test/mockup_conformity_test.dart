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

  testWidgets('Statistiques → réglages de l\'en-tête → palette Océan', (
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
    Color background() => tester
        .widget<ColoredBox>(find.byKey(const Key('app.background')))
        .color;

    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Tous les comptes'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('stats.settings')));
    await tester.pumpAndSettle();
    expect(find.text('Dépenses · 8'), findsOneWidget);

    await tester.tap(find.byKey(const Key('settings.palette.ocean')));
    await tester.pumpAndSettle();
    expect(background(), const Color(0xFFF3F5F7));
  });
}
