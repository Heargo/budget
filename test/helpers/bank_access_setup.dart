import 'package:budget/application/providers.dart';
import 'package:budget/data/secure/fake_banking_key.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../fixtures/keys/test_keys.dart';
import 'fake_certificate_sharer.dart';
import 'fake_secret_store.dart';

/// The application id used by the tests (a valid UUID).
const testApplicationId = '3f2b8c1e-5d4a-4e7b-9c60-1a2b3c4d5e6f';

/// A [FakeBankingKey] on the test fixtures key.
FakeBankingKey testBankingKey({bool authAccepted = true}) => FakeBankingKey(
  privateKeyPem: testPrivateKeyPem,
  certificatePem: testCertificatePem,
  authAccepted: authAccepted,
);

/// Provider overrides wiring the three bank access boundaries to fakes.
List<Override> bankAccessOverrides({
  required FakeBankingKey key,
  required FakeSecretStore store,
  required FakeCertificateSharer sharer,
}) => [
  bankingKeyProvider.overrideWithValue(key),
  secretStoreProvider.overrideWithValue(store),
  certificateSharerProvider.overrideWithValue(sharer),
];
