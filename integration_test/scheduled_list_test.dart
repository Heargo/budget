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

  testWidgets('Comptes → Tout voir → pause Assurance auto → "En pause" → '
      'modify Loyer to 910 € → the list shows −910,00 €', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    final all = find.byKey(const Key('scheduled.all'));
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(find.text('Actifs'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scheduledList.row.sp-01.switch')));
    await tester.pumpAndSettle();
    expect(find.text('En pause'), findsOneWidget);
    expect(
      tester
          .widget<Switch>(
            find.byKey(const Key('scheduledList.row.sp-01.switch')),
          )
          .value,
      isFalse,
    );

    await tester.tap(find.byKey(const Key('scheduledList.row.sp-04')));
    await tester.pumpAndSettle();
    expect(find.text('Modifier le paiement programmé'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('add.amount')), '910,00');
    await tester.pump();
    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pumpAndSettle();

    expect(find.text('Modifier le paiement programmé'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('scheduledList.row.sp-04')),
        matching: find.text('−910,00 €'),
      ),
      findsOneWidget,
    );
  });
}
