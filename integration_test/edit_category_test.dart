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

  testWidgets('Réglages → Courses → renommer en Épicerie', (tester) async {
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
    await tester.tap(find.byTooltip('Courses'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Épicerie');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Épicerie'), findsOneWidget);
    expect(find.byTooltip('Courses'), findsNothing);
    final row = await (db.select(
      db.categories,
    )..where((c) => c.id.equals('cat-groceries'))).getSingle();
    expect(row.name, 'Épicerie');
  });
}
