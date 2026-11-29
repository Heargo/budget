import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/enable_banking_sync_setup.dart';
import '../test/helpers/failing_banking_key.dart';
import '../test/helpers/fake_certificate_sharer.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro en échec → Réglages → Journal : l\'erreur est visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final server = SyncBankServer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          secretStoreProvider.overrideWithValue(connectedStore()),
          certificateSharerProvider.overrideWithValue(FakeCertificateSharer()),
          bankingKeyProvider.overrideWithValue(PlatformFailingKey()),
          bankHttpClientProvider.overrideWithValue(server.client),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synchroniser maintenant'));
    await tester.pumpAndSettle();
    expect(find.text('Erreur inattendue'), findsOneWidget);

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.log')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.log')));
    await tester.pumpAndSettle();

    expect(find.textContaining(failingKeyCode), findsWidgets);
  });
}
