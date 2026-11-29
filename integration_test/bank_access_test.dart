import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/bank_access_setup.dart';
import '../test/helpers/fake_certificate_sharer.dart';
import '../test/helpers/fake_file_gateway.dart';
import '../test/helpers/fake_secret_store.dart';
import '../test/helpers/key_backup_setup.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Accès bancaire → Configurer → Accès configuré', (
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
          ...bankAccessOverrides(
            key: testBankingKey(),
            store: FakeSecretStore(),
            sharer: FakeCertificateSharer(),
          ),
          fileGatewayProvider.overrideWithValue(FakeFileGateway()),
          ...keyBackupOverrides(),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    for (final key in [
      'settings.bank.configure',
      'bank.generate',
      'bank.passphrase.submit',
      'bank.share',
    ]) {
      if (key == 'bank.passphrase.submit') {
        await tester.enterText(
          find.byKey(const Key('bank.passphrase')),
          testPassphrase,
        );
        await tester.enterText(
          find.byKey(const Key('bank.passphrase.confirm')),
          testPassphrase,
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
    }
    await tester.enterText(
      find.byKey(const Key('bank.appId')),
      testApplicationId,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bank.save')));
    await tester.pumpAndSettle();

    expect(find.text('Accès configuré'), findsOneWidget);
  });
}
