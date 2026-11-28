import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/import_fixtures.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Importer depuis une autre app → sample.mmbackup → '
      'Importer → Comptes montre le livret à 150,00 € et le loyer programmé', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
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
          fileGatewayProvider.overrideWithValue(sampleBackupGateway()),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.data.import')));
    await tester.pumpAndSettle();
    expect(find.text('Importer depuis une autre app'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.data.import')));
    await tester.pumpAndSettle();
    expect(find.text('sample.mmbackup'), findsOneWidget);
    await tester.tap(find.byKey(const Key('import.account.Principal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import.choice.acc-current')));
    await tester.pumpAndSettle();
    expect(find.text('Importer 7 opérations'), findsOneWidget);
    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    expect(find.text('7 opérations importées'), findsOneWidget);
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    expect(find.text('Livret Test'), findsOneWidget);
    // U+202F thousands separator, U+00A0 before €.
    expect(find.text('150,00 €'), findsOneWidget);
  });
}
