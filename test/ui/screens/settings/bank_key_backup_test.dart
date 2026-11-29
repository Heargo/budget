import 'dart:convert';
import 'dart:typed_data';

import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/key_backup.dart';
import 'package:budget/data/secure/fake_banking_key.dart';
import 'package:budget/domain/file_gateway.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../fixtures/keys/key_variants.dart';
import '../../../fixtures/keys/test_keys.dart';
import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/fake_secret_store.dart';
import '../../../helpers/key_backup_setup.dart';
import '../../../helpers/openssl.dart';
import '../../../helpers/pump_app.dart';

class _Setup {
  _Setup(this.gateway)
    : key = otherBankingKey(),
      store = FakeSecretStore(),
      sharer = FakeCertificateSharer();

  final FakeFileGateway gateway;
  final FakeBankingKey key;
  final FakeSecretStore store;
  final FakeCertificateSharer sharer;
}

/// Lets real-time work (key generation, PBKDF2) finish, then settles frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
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

Future<_Setup> _openSheet(WidgetTester tester, FakeFileGateway gateway) async {
  final setup = _Setup(gateway);
  await pumpApp(
    tester,
    overrides: [
      ...bankAccessOverrides(
        key: setup.key,
        store: setup.store,
        sharer: setup.sharer,
      ),
      fileGatewayProvider.overrideWithValue(gateway),
      ...keyBackupOverrides(),
    ],
  );
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await _tap(tester, 'settings.bank.configure');
  return setup;
}

Future<void> _generateAndBackup(
  WidgetTester tester, {
  String passphrase = testPassphrase,
  String? confirm,
}) async {
  await _tap(tester, 'bank.generate');
  await _enter(tester, 'bank.passphrase', passphrase);
  await _enter(tester, 'bank.passphrase.confirm', confirm ?? passphrase);
  await _tap(tester, 'bank.passphrase.submit');
}

Future<void> _enterIdAndSave(WidgetTester tester) async {
  await _enter(tester, 'bank.appId', testApplicationId);
  await _tap(tester, 'bank.save');
}

FakeFileGateway _gatewayPicking(String name, List<int> bytes) =>
    FakeFileGateway(
      pickResult: PickedFile(name: name, bytes: bytes),
    );

Future<Uint8List> _backupBytes() => encryptKeyBackup(
  fixtureKeyMaterial(),
  testPassphrase,
  iterations: testBackupIterations,
);

/// Whether the key of [setup] now signs with the fixture key.
Future<bool> _signsWithFixtureKey(WidgetTester tester, _Setup setup) async {
  final message = utf8.encode('header.payload');
  final signature = await tester.runAsync<List<int>>(
    () => setup.key.sign(message),
  );
  final ok = await tester.runAsync(
    () => opensslVerifies(testCertificatePem, message, signature as List<int>),
  );
  return ok ?? false;
}

void main() {
  group('Générer et sauvegarder', () {
    testWidgets('saves an encrypted backup that opens with the passphrase', (
      tester,
    ) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(tester);

      expect(setup.gateway.saved, hasLength(1));
      final saved = setup.gateway.saved.single;
      expect(saved.suggestedName, 'budget-banking-key-2026-11-27.json');
      expect(saved.mimeType, 'application/json');
      expect(utf8.decode(saved.bytes), isNot(contains('PRIVATE KEY')));
      final material = await tester.runAsync<BankingKeyMaterial>(
        () => decryptKeyBackup(
          saved.bytes,
          testPassphrase,
          minIterations: testBackupIterations,
        ),
      );
      expect(material!.pkcs8, fixtureKeyMaterial().pkcs8);
      expect(material.certificatePem, testCertificatePem);
    });

    testWidgets('imports the saved key: sign verifies with its certificate', (
      tester,
    ) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(tester);

      expect(await setup.key.exists(), isTrue);
      expect(await setup.key.certificatePem(), testCertificatePem);
      expect(await _signsWithFixtureKey(tester, setup), isTrue);
    });

    testWidgets('then share and application id → Accès configuré', (
      tester,
    ) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(tester);
      await _tap(tester, 'bank.share');
      await _enterIdAndSave(tester);

      expect(setup.sharer.shared, [testCertificatePem]);
      expect(setup.store.values[SecretKeys.applicationId], testApplicationId);
      expect(find.text('Accès configuré'), findsOneWidget);
    });

    testWidgets('a passphrase of exactly 12 characters is accepted', (
      tester,
    ) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(tester, passphrase: 'short phrase');

      expect(setup.gateway.saved, hasLength(1));
      expect(await setup.key.exists(), isTrue);
    });

    testWidgets('11 characters: error, no file, nothing imported', (
      tester,
    ) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(tester, passphrase: 'elevenchars');

      expect(find.byKey(const Key('bank.passphrase.error')), findsOneWidget);
      expect(setup.gateway.saved, isEmpty);
      expect(await setup.key.exists(), isFalse);
    });

    testWidgets('a confirmation that differs is refused', (tester) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _generateAndBackup(
        tester,
        passphrase: testPassphrase,
        confirm: 'correct horse batterz',
      );

      expect(find.byKey(const Key('bank.passphrase.error')), findsOneWidget);
      expect(setup.gateway.saved, isEmpty);
      expect(await setup.key.exists(), isFalse);
    });

    testWidgets(
      'without a saved backup (picker cancelled) nothing is imported',
      (tester) async {
        final setup = await _openSheet(
          tester,
          FakeFileGateway(saveResult: false),
        );

        await _generateAndBackup(tester);

        expect(setup.gateway.saved, hasLength(1));
        expect(await setup.key.exists(), isFalse);
        expect(setup.key.generateCount, 0);
        expect(find.text('Accès configuré'), findsNothing);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const Key('bank.share')))
              .onPressed,
          isNull,
        );
      },
    );
  });

  testWidgets(
    'a failing saveFile (StateError) shows an error, imports nothing',
    (tester) async {
      final setup = await _openSheet(
        tester,
        FakeFileGateway(saveError: StateError('disk full')),
      );

      await _generateAndBackup(tester);

      expect(find.byKey(const Key('bank.generate.error')), findsOneWidget);
      expect(await setup.key.exists(), isFalse);
      expect(setup.key.generateCount, 0);
      expect(find.text('Accès configuré'), findsNothing);
    },
  );

  group('Importer une clé', () {
    testWidgets('a backup + its passphrase → id → Accès configuré', (
      tester,
    ) async {
      final bytes = (await tester.runAsync(_backupBytes))!;
      final gateway = _gatewayPicking(
        'budget-banking-key-2026-11-27.json',
        bytes,
      );
      final setup = await _openSheet(tester, gateway);

      await _tap(tester, 'bank.import');
      await _enter(tester, 'bank.passphrase', testPassphrase);
      await _tap(tester, 'bank.passphrase.submit');
      // The certificate is already registered: no sharing step.
      await _enterIdAndSave(tester);

      expect(gateway.pickRequests.single, containsAll(['json', 'pem']));
      expect(await setup.key.certificatePem(), testCertificatePem);
      expect(await _signsWithFixtureKey(tester, setup), isTrue);
      expect(setup.sharer.shared, isEmpty);
      expect(setup.store.values[SecretKeys.applicationId], testApplicationId);
      expect(find.text('Accès configuré'), findsOneWidget);
    });

    testWidgets('a wrong passphrase shows an error and imports nothing', (
      tester,
    ) async {
      final bytes = (await tester.runAsync(_backupBytes))!;
      final setup = await _openSheet(
        tester,
        _gatewayPicking('backup.json', bytes),
      );

      await _tap(tester, 'bank.import');
      await _enter(tester, 'bank.passphrase', 'not the right phrase');
      await _tap(tester, 'bank.passphrase.submit');

      expect(find.byKey(const Key('bank.import.error')), findsOneWidget);
      expect(await setup.key.exists(), isFalse);
      expect(setup.store.values, isEmpty);
      expect(find.text('Accès configuré'), findsNothing);
    });

    for (final (label, pem) in [
      ('PKCS#8 (BEGIN PRIVATE KEY)', testPrivateKeyPem),
      ('PKCS#1 (BEGIN RSA PRIVATE KEY)', testPrivateKeyPkcs1Pem),
    ]) {
      testWidgets('an unencrypted $label PEM → id → Accès configuré', (
        tester,
      ) async {
        final setup = await _openSheet(
          tester,
          _gatewayPicking('key.pem', utf8.encode(pem)),
        );

        await _tap(tester, 'bank.import');
        // No passphrase is asked for a plain PEM.
        expect(find.byKey(const Key('bank.passphrase')), findsNothing);
        await _enterIdAndSave(tester);

        expect(await _signsWithFixtureKey(tester, setup), isTrue);
        expect(setup.store.values[SecretKeys.applicationId], testApplicationId);
        expect(find.text('Accès configuré'), findsOneWidget);
      });
    }

    for (final (label, name, bytes) in [
      ('a text file', 'notes.txt', utf8.encode('hello')),
      ('an EC key', 'ec.pem', utf8.encode(testEcPrivateKeyPem)),
      ('an unrelated JSON', 'x.json', utf8.encode('{"format": "other"}')),
    ]) {
      testWidgets('$label shows an error and imports nothing', (tester) async {
        final setup = await _openSheet(tester, _gatewayPicking(name, bytes));

        await _tap(tester, 'bank.import');

        expect(find.byKey(const Key('bank.import.error')), findsOneWidget);
        expect(await setup.key.exists(), isFalse);
        expect(setup.store.values, isEmpty);
        expect(find.text('Accès configuré'), findsNothing);
      });
    }

    testWidgets('a cancelled picker changes nothing', (tester) async {
      final setup = await _openSheet(tester, FakeFileGateway());

      await _tap(tester, 'bank.import');

      expect(await setup.key.exists(), isFalse);
      expect(find.byKey(const Key('bank.import.error')), findsNothing);
    });
  });
}
