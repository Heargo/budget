import 'dart:convert';

import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/key_backup.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/fixtures/keys/test_keys.dart';
import '../test/helpers/bank_access_setup.dart';
import '../test/helpers/fake_certificate_sharer.dart';
import '../test/helpers/fake_file_gateway.dart';
import '../test/helpers/fake_secret_store.dart';
import '../test/helpers/key_backup_setup.dart';
import '../test/helpers/pump_app.dart';

/// Lets key generation and PBKDF2 finish, then settles the frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)));
  await _settle(tester);
}

Future<void> _enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(Key(key)), text);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Configurer → Générer et sauvegarder → id → Accès configuré', (
    tester,
  ) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final key = otherBankingKey();
    final gateway = FakeFileGateway();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          ...bankAccessOverrides(
            key: key,
            store: FakeSecretStore(),
            sharer: FakeCertificateSharer(),
          ),
          fileGatewayProvider.overrideWithValue(gateway),
          ...keyBackupOverrides(),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await _tap(tester, 'settings.bank.configure');
    await _tap(tester, 'bank.generate');
    await _enter(tester, 'bank.passphrase', testPassphrase);
    await _enter(tester, 'bank.passphrase.confirm', testPassphrase);
    await _tap(tester, 'bank.passphrase.submit');
    await _tap(tester, 'bank.share');
    await _enter(tester, 'bank.appId', testApplicationId);
    await _tap(tester, 'bank.save');

    expect(find.text('Accès configuré'), findsOneWidget);
    expect(gateway.saved, hasLength(1));
    expect(
      gateway.saved.single.suggestedName,
      'budget-banking-key-2026-11-27.json',
    );
    final material = await decryptKeyBackup(
      gateway.saved.single.bytes,
      testPassphrase,
      minIterations: testBackupIterations,
    );
    expect(material.certificatePem, testCertificatePem);
    expect(await key.certificatePem(), testCertificatePem);
    expect(base64.encode(material.pkcs8), isNotEmpty);
  });
}
