import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/bank_access_setup.dart';
import '../test/helpers/enable_banking_sync_setup.dart';
import '../test/helpers/fake_certificate_sharer.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Lancement : dernière synchro > 24 h → synchro faite, '
      "l'accueil s'affiche", (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final seed = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await seed
        .read(bankSyncRepositoryProvider)
        .setLastSync(DateTime(2026, 11, 20, 10));
    seed.dispose();
    final server = SyncBankServer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          ...bankAccessOverrides(
            key: testBankingKey(),
            store: connectedStore(),
            sharer: FakeCertificateSharer(),
          ),
          bankHttpClientProvider.overrideWithValue(server.client),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();

    expect(server.paths, contains('/accounts/acc-uid-1/transactions'));
    expect(find.text('Dépenses du mois'), findsOneWidget);
    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    expect(find.text("Dernière synchro aujourd'hui 10:00"), findsOneWidget);
  });
}
