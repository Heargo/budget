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

  testWidgets('Paiements programmés → Loyer → pastille date → Cette échéance '
      '→ un jour plus tard → Valider → Enregistrer → la ligne montre la '
      'nouvelle date et "Décalée"', (tester) async {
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

    final row = find.byKey(const Key('scheduledList.row.sp-04'));
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add.date')));
    await tester.pumpAndSettle();
    final sheet = find.byKey(const Key('shiftSheet'));
    expect(sheet, findsOneWidget);
    await tester.tap(find.byKey(const Key('shiftSheet.scope.one')));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: sheet, matching: find.text('3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shiftSheet.ok')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pumpAndSettle();

    expect(find.text('Modifier le paiement programmé'), findsNothing);
    expect(find.descendant(of: row, matching: find.text('3')), findsOneWidget);
    expect(
      find.descendant(
        of: row,
        matching: find.textContaining('Décalée · prévue le 2 déc.'),
      ),
      findsOneWidget,
    );
  });
}
