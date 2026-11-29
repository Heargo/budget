import 'dart:convert';
import 'dart:typed_data';

import 'package:budget/data/banking/key_backup.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';

import '../../fixtures/keys/key_variants.dart';
import '../../fixtures/keys/other_test_key.dart';
import '../../fixtures/keys/test_keys.dart';
import '../../helpers/key_backup_setup.dart';
import '../../helpers/openssl.dart';

const _iterations = 1000;

Future<Uint8List> _backup({
  String passphrase = testPassphrase,
  int iterations = _iterations,
}) =>
    encryptKeyBackup(fixtureKeyMaterial(), passphrase, iterations: iterations);

Map<String, dynamic> _json(List<int> bytes) =>
    jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;

Map<String, dynamic> _sub(Map<String, dynamic> json, String key) =>
    json[key] as Map<String, dynamic>;

void main() {
  group('generateBankingKeyMaterial', () {
    test('makes an RSA 2048 key and a self-signed certificate', () async {
      final material = await generateBankingKeyMaterial();

      expect(
        material.certificatePem,
        startsWith('-----BEGIN CERTIFICATE-----'),
      );
      expect(material.certificatePem, isNot(contains('PRIVATE KEY')));
      expect(await opensslIsSelfSignedRsa2048(material.certificatePem), isTrue);
      // The private key (PKCS#8 DER) matches the certificate's public key.
      final message = utf8.encode('header.payload');
      final signature = await opensslSign(material.pkcs8, message);
      expect(
        await opensslVerifies(material.certificatePem, message, signature),
        isTrue,
      );
    }, timeout: const Timeout(Duration(seconds: 120)));
  });

  group('encryptKeyBackup / decryptKeyBackup', () {
    test('round trip gives back the key and the certificate', () async {
      final bytes = await _backup();

      final material = await decryptKeyBackup(
        bytes,
        testPassphrase,
        minIterations: _iterations,
      );

      expect(material.pkcs8, fixtureKeyMaterial().pkcs8);
      expect(material.certificatePem, testCertificatePem);
    });

    test('a wrong passphrase throws WrongPassphrase', () async {
      final bytes = await _backup();

      await expectLater(
        decryptKeyBackup(
          bytes,
          'not the right phrase',
          minIterations: _iterations,
        ),
        throwsA(isA<WrongPassphrase>()),
      );
    });

    test('the file is readable JSON describing the format', () async {
      final json = _json(await _backup());

      expect(json['format'], 'budget-banking-key');
      expect(json['version'], 1);
      expect(_sub(json, 'kdf')['name'], 'PBKDF2-HMAC-SHA256');
      expect(_sub(json, 'kdf')['iterations'], _iterations);
      expect(base64.decode(_sub(json, 'kdf')['salt'] as String), hasLength(16));
      expect(_sub(json, 'cipher')['name'], 'AES-256-GCM');
      expect(
        base64.decode(_sub(json, 'cipher')['nonce'] as String),
        hasLength(12),
      );
      expect(json['ciphertext'], isA<String>());
    });

    test('the file holds no private key in clear', () async {
      final text = utf8.decode(await _backup());

      expect(text, isNot(contains('PRIVATE KEY')));
      final body = base64.encode(fixtureKeyMaterial().pkcs8);
      expect(text, isNot(contains(body.substring(0, 40))));
      expect(text, isNot(contains(testPassphrase)));
    });

    test('salt and nonce are random: two backups differ', () async {
      final a = _json(await _backup());
      final b = _json(await _backup());

      expect(_sub(a, 'kdf')['salt'], isNot(_sub(b, 'kdf')['salt']));
      expect(_sub(a, 'cipher')['nonce'], isNot(_sub(b, 'cipher')['nonce']));
      expect(a['ciphertext'], isNot(b['ciphertext']));
    });

    test(
      'decrypts with an independent PBKDF2 + AES-GCM implementation',
      () async {
        final json = _json(await _backup());
        final kdf = json['kdf'] as Map<String, dynamic>;
        final key =
            (PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))..init(
                  Pbkdf2Parameters(
                    base64.decode(kdf['salt'] as String),
                    kdf['iterations'] as int,
                    32,
                  ),
                ))
                .process(Uint8List.fromList(utf8.encode(testPassphrase)));
        final gcm = GCMBlockCipher(AESEngine())
          ..init(
            false,
            AEADParameters(
              KeyParameter(key),
              128,
              base64.decode(_sub(json, 'cipher')['nonce'] as String),
              Uint8List(0),
            ),
          );

        final plain = gcm.process(base64.decode(json['ciphertext'] as String));

        final inner = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
        expect(
          base64.decode(inner['pkcs8'] as String),
          fixtureKeyMaterial().pkcs8,
        );
        expect(inner['certificate'], testCertificatePem);
      },
    );

    test('a tampered ciphertext is refused', () async {
      final json = _json(await _backup());
      final cipher = base64.decode(json['ciphertext'] as String);
      cipher[0] ^= 0xff;
      json['ciphertext'] = base64.encode(cipher);

      await expectLater(
        decryptKeyBackup(
          utf8.encode(jsonEncode(json)),
          testPassphrase,
          minIterations: _iterations,
        ),
        throwsA(isA<BudgetError>()),
      );
    });

    test('the production iteration count is high', () {
      expect(defaultKeyBackupIterations, greaterThanOrEqualTo(600000));
    });
  });

  group('keyBackupFileName', () {
    test('is budget-banking-key-<date>.json', () {
      expect(
        keyBackupFileName(DateTime(2026, 11, 27, 10)),
        'budget-banking-key-2026-11-27.json',
      );
    });
  });

  group('detectKeyFile', () {
    test('tells a backup, a PEM key and anything else apart', () async {
      expect(detectKeyFile(await _backup()), KeyFileKind.backup);
      expect(detectKeyFile(utf8.encode(testPrivateKeyPem)), KeyFileKind.pem);
      expect(
        detectKeyFile(utf8.encode(testPrivateKeyPkcs1Pem)),
        KeyFileKind.pem,
      );
      expect(detectKeyFile(utf8.encode('hello')), KeyFileKind.invalid);
      expect(
        detectKeyFile(utf8.encode('{"format": "other"}')),
        KeyFileKind.invalid,
      );
    });
  });

  group('readPrivateKeyPem', () {
    test('reads a PKCS#8 key (BEGIN PRIVATE KEY)', () async {
      final material = readPrivateKeyPem(testPrivateKeyPem);

      expect(material.pkcs8, fixtureKeyMaterial().pkcs8);
    });

    test('reads a PKCS#1 key (BEGIN RSA PRIVATE KEY) as the same PKCS#8', () {
      final material = readPrivateKeyPem(testPrivateKeyPkcs1Pem);

      expect(material.pkcs8, fixtureKeyMaterial().pkcs8);
    });

    test('rebuilds a certificate for the key', () async {
      final material = readPrivateKeyPem(testPrivateKeyPkcs1Pem);

      expect(await opensslIsSelfSignedRsa2048(material.certificatePem), isTrue);
      expect(
        await opensslPublicKey(material.certificatePem),
        await opensslPublicKey(testCertificatePem),
      );
      final message = utf8.encode('header.payload');
      final signature = await opensslSign(material.pkcs8, message);
      expect(
        await opensslVerifies(material.certificatePem, message, signature),
        isTrue,
      );
    });

    test('refuses an EC key, a certificate and plain text', () {
      for (final text in [
        testEcPrivateKeyPem,
        testCertificatePem,
        'hello',
        '',
        '-----BEGIN PRIVATE KEY-----\nnot base64 at all\n-----END PRIVATE KEY-----',
      ]) {
        expect(
          () => readPrivateKeyPem(text),
          throwsA(isA<InvalidKeyFile>()),
          reason: text,
        );
      }
    });
  });

  group('decryptKeyBackup on a bad file', () {
    test('plain text and unrelated JSON throw InvalidKeyFile', () async {
      for (final bytes in [
        utf8.encode('hello'),
        utf8.encode('{"format": "budget-backup", "version": 1}'),
        <int>[],
      ]) {
        await expectLater(
          decryptKeyBackup(bytes, testPassphrase),
          throwsA(isA<InvalidKeyFile>()),
        );
      }
    });
  });

  group('decryptKeyBackup hostile files (review)', () {
    Future<void> expectRefused(
      Map<String, dynamic> json, {
      bool wrongPassphraseToo = false,
    }) async {
      final bytes = utf8.encode(jsonEncode(json));
      try {
        await decryptKeyBackup(bytes, testPassphrase);
        fail('expected a refusal');
      } on InvalidKeyFile {
        // expected
      } on WrongPassphrase {
        if (!wrongPassphraseToo) rethrow;
      }
    }

    for (final iterations in [0, 1, 99999, 1000000000000]) {
      test('$iterations announced iterations → InvalidKeyFile', () async {
        final json = _json(await _backup());
        _sub(json, 'kdf')['iterations'] = iterations;

        await expectLater(
          decryptKeyBackup(utf8.encode(jsonEncode(json)), testPassphrase),
          throwsA(isA<InvalidKeyFile>()),
        );
      });
    }

    test('a ciphertext shorter than the GCM tag is refused', () async {
      final json = _json(await _backup());
      json['ciphertext'] = base64.encode(List.filled(10, 1));

      await expectRefused(json, wrongPassphraseToo: true);
    });

    test('an invalid base64 ciphertext, salt or nonce is refused', () async {
      for (final mutate in <void Function(Map<String, dynamic>)>[
        (j) => j['ciphertext'] = 'not base64!!',
        (j) => _sub(j, 'kdf')['salt'] = 'not base64!!',
        (j) => _sub(j, 'cipher')['nonce'] = 'not base64!!',
      ]) {
        final json = _json(await _backup());
        mutate(json);
        await expectRefused(json, wrongPassphraseToo: true);
      }
    });

    test(
      'a certificate that does not match the key → InvalidKeyFile',
      () async {
        final bytes = await encryptKeyBackup(
          BankingKeyMaterial(
            pkcs8: fixtureKeyMaterial().pkcs8,
            certificatePem: otherCertificatePem,
          ),
          testPassphrase,
          iterations: _iterations,
        );

        await expectLater(
          decryptKeyBackup(bytes, testPassphrase, minIterations: _iterations),
          throwsA(isA<InvalidKeyFile>()),
        );
      },
    );
  });
}
