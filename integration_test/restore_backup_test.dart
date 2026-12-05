import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/file_gateway.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/backup_fixtures.dart';
import '../test/helpers/fake_file_gateway.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Restaurer une sauvegarde de 2 opérations → '
      "l'accueil ne montre plus que ces 2 opérations", (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final gateway = FakeFileGateway(
      pickResult: PickedFile(
        name: 'budget-2026-11-27.json',
        bytes: backupBytes(twoOperationBackupJson()),
      ),
    );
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
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.text('Pharmacie du Marché'), findsOneWidget);

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.data.restore')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.data.restore')));
    await tester.pumpAndSettle();
    expect(
      find.text('Remplace les données actuelles (23 opérations)'),
      findsOneWidget,
    );
    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();

    expect(find.text('Sauvegarde restaurée'), findsOneWidget);
    expect(find.text('Auchan'), findsOneWidget);
    expect(find.text('Navigo'), findsOneWidget);
    expect(find.text('Boulangerie'), findsNothing);
    expect(find.text('Pharmacie du Marché'), findsNothing);
  });
}
