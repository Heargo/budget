import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/keys/other_test_key.dart';
import '../../fixtures/keys/test_keys.dart';
import '../../helpers/bank_access_setup.dart';
import '../../helpers/key_backup_setup.dart';
import '../../helpers/openssl.dart';

void main() {
  test(
    'importKey makes the key exist and sign with the imported key',
    () async {
      final key = otherBankingKey();
      expect(await key.exists(), isFalse);

      await key.importKey(fixtureKeyMaterial().pkcs8, testCertificatePem);

      expect(await key.exists(), isTrue);
      expect(await key.certificatePem(), testCertificatePem);
      final message = utf8.encode('header.payload');
      final signature = await key.sign(message);
      expect(
        await opensslVerifies(testCertificatePem, message, signature),
        isTrue,
      );
      expect(
        await opensslVerifies(otherCertificatePem, message, signature),
        isFalse,
      );
    },
  );

  test('importKey replaces a key that was already there', () async {
    final key = otherBankingKey();
    await key.generate();

    await key.importKey(fixtureKeyMaterial().pkcs8, testCertificatePem);

    expect(await key.certificatePem(), testCertificatePem);
    final message = utf8.encode('again');
    expect(
      await opensslVerifies(
        testCertificatePem,
        message,
        await key.sign(message),
      ),
      isTrue,
    );
  });

  test('importKey does not count as a generate', () async {
    final key = otherBankingKey();

    await key.importKey(fixtureKeyMaterial().pkcs8, testCertificatePem);

    expect(key.generateCount, 0);
  });

  test('a failing importKey leaves the previous key usable', () async {
    final key = testBankingKey()..failImport = true;
    await key.generate();

    await expectLater(
      key.importKey(fixtureKeyMaterial().pkcs8, otherCertificatePem),
      throwsA(anything),
    );

    expect(await key.exists(), isTrue);
    expect(await key.certificatePem(), testCertificatePem);
    final message = utf8.encode('still the old key');
    expect(
      await opensslVerifies(
        testCertificatePem,
        message,
        await key.sign(message),
      ),
      isTrue,
    );
  });
}
