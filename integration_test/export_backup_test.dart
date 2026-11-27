import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/fake_file_gateway.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Exporter une sauvegarde → Enregistrer → message', (
    tester,
  ) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final gateway = FakeFileGateway();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          fileGatewayProvider.overrideWithValue(gateway),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.data.export')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.data.export')));
    await tester.pumpAndSettle();
    expect(find.text('budget-2026-11-27.json'), findsOneWidget);
    await tester.tap(find.text('Enregistrer le fichier'));
    await tester.pumpAndSettle();

    expect(find.text('Sauvegarde enregistrée'), findsOneWidget);
    expect(gateway.saved.single.suggestedName, 'budget-2026-11-27.json');
  });
}
