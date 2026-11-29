import 'package:budget/application/providers.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../fixtures/keys/test_keys.dart';
import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/fake_secret_store.dart';
import '../../../helpers/key_backup_setup.dart';
import '../../../helpers/pump_app.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Runs the whole « Configurer » sheet up to the id field.
Future<void> _generateAndShare(WidgetTester tester) async {
  await _tap(tester, const Key('settings.bank.configure'));
  await _tap(tester, const Key('bank.generate'));
  await tester.enterText(
    find.byKey(const Key('bank.passphrase')),
    testPassphrase,
  );
  await tester.enterText(
    find.byKey(const Key('bank.passphrase.confirm')),
    testPassphrase,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('bank.passphrase.submit')));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pumpAndSettle();
  await _tap(tester, const Key('bank.share'));
}

Future<void> _enterIdAndSave(WidgetTester tester, String id) async {
  await tester.enterText(find.byKey(const Key('bank.appId')), id);
  await tester.pumpAndSettle();
  await _tap(tester, const Key('bank.save'));
}

void main() {
  testWidgets('Configurer: generate, share, enter a UUID → Accès configuré', (
    tester,
  ) async {
    final key = testBankingKey();
    final store = FakeSecretStore();
    final sharer = FakeCertificateSharer();
    await pumpApp(
      tester,
      overrides: [
        ...bankAccessOverrides(key: key, store: store, sharer: sharer),
        fileGatewayProvider.overrideWithValue(FakeFileGateway()),
        ...keyBackupOverrides(),
      ],
    );
    await _openSettings(tester);
    expect(find.text('Non configuré'), findsOneWidget);

    await _generateAndShare(tester);
    await _enterIdAndSave(tester, testApplicationId);

    expect(await key.exists(), isTrue);
    expect(sharer.shared, [testCertificatePem]);
    expect(store.values[SecretKeys.applicationId], testApplicationId);
    expect(find.text('Accès configuré'), findsOneWidget);
  });

  testWidgets('an invalid id shows an error and writes nothing', (
    tester,
  ) async {
    final store = FakeSecretStore();
    await pumpApp(
      tester,
      overrides: [
        ...bankAccessOverrides(
          key: testBankingKey(),
          store: store,
          sharer: FakeCertificateSharer(),
        ),
        fileGatewayProvider.overrideWithValue(FakeFileGateway()),
        ...keyBackupOverrides(),
      ],
    );
    await _openSettings(tester);
    await _generateAndShare(tester);

    await _enterIdAndSave(tester, 'not-a-uuid');

    expect(find.byKey(const Key('bank.appId.error')), findsOneWidget);
    expect(store.values, isEmpty);
    expect(find.text('Accès configuré'), findsNothing);
  });

  testWidgets('an invalidated key shows Clé à régénérer', (tester) async {
    final key = testBankingKey();
    await key.generate();
    key.invalidate();
    await pumpApp(
      tester,
      overrides: bankAccessOverrides(
        key: key,
        store: FakeSecretStore({SecretKeys.applicationId: testApplicationId}),
        sharer: FakeCertificateSharer(),
      ),
    );
    await _openSettings(tester);

    expect(find.text('Clé à régénérer'), findsOneWidget);
    expect(find.text('Accès configuré'), findsNothing);
  });

  testWidgets('Régénérer la clé asks for confirmation first', (tester) async {
    final key = testBankingKey();
    await key.generate();
    final generated = key.generateCount;
    await pumpApp(
      tester,
      overrides: bankAccessOverrides(
        key: key,
        store: FakeSecretStore({SecretKeys.applicationId: testApplicationId}),
        sharer: FakeCertificateSharer(),
      ),
    );
    await _openSettings(tester);
    expect(find.text('Accès configuré'), findsOneWidget);

    await _tap(tester, const Key('settings.bank.regenerate'));
    expect(find.byKey(const Key('bank.regenerate.confirm')), findsOneWidget);
    await _tap(tester, const Key('bank.regenerate.cancel'));
    expect(key.generateCount, generated);

    await _tap(tester, const Key('settings.bank.regenerate'));
    await _tap(tester, const Key('bank.regenerate.confirm'));
    expect(key.generateCount, generated + 1);
  });
}
