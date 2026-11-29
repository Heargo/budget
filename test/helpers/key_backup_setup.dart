import 'dart:convert';

import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/key_backup.dart';
import 'package:budget/data/secure/fake_banking_key.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../fixtures/keys/other_test_key.dart';
import '../fixtures/keys/test_keys.dart';

/// PBKDF2 iterations used by the tests (production uses far more).
const testBackupIterations = 1000;

/// A passphrase accepted by the sheet (12 characters or more).
const testPassphrase = 'correct horse battery';

/// The fixture key of `test_keys.dart` as key material, decoded by hand.
BankingKeyMaterial fixtureKeyMaterial() => BankingKeyMaterial(
  pkcs8: base64.decode(
    testPrivateKeyPem
        .split('\n')
        .where((l) => l.isNotEmpty && !l.startsWith('-----'))
        .join(),
  ),
  certificatePem: testCertificatePem,
);

/// A fake Keystore that holds the "other" key until something is imported, so
/// a test can tell which key ends up signing.
FakeBankingKey otherBankingKey() => FakeBankingKey(
  privateKeyPem: otherPrivateKeyPem,
  certificatePem: otherCertificatePem,
);

/// Fast backup crypto and a generator that returns the fixture key at once.
List<Override> keyBackupOverrides() => [
  keyBackupIterationsProvider.overrideWithValue(testBackupIterations),
  keyBackupMinIterationsProvider.overrideWithValue(testBackupIterations),
  keyMaterialGeneratorProvider.overrideWithValue(
    () async => fixtureKeyMaterial(),
  ),
];
