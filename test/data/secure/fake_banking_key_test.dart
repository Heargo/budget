import 'dart:convert';
import 'dart:io';

import 'package:budget/domain/banking_key.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/bank_access_setup.dart';

/// Verifies [signature] of [message] against the public key of [certificatePem]
/// with the system openssl, independently of the code under test.
Future<bool> _verifies(
  String certificatePem,
  List<int> message,
  List<int> signature,
) async {
  final dir = Directory.systemTemp.createTempSync('banking_key_test');
  try {
    File('${dir.path}/cert.pem').writeAsStringSync(certificatePem);
    File('${dir.path}/msg').writeAsBytesSync(message);
    File('${dir.path}/sig').writeAsBytesSync(signature);
    final pub = await Process.run('openssl', [
      'x509',
      '-in',
      '${dir.path}/cert.pem',
      '-pubkey',
      '-noout',
    ], stdoutEncoding: utf8);
    expect(pub.exitCode, 0, reason: '${pub.stderr}');
    File('${dir.path}/pub.pem').writeAsStringSync(pub.stdout as String);
    final verify = await Process.run('openssl', [
      'dgst',
      '-sha256',
      '-verify',
      '${dir.path}/pub.pem',
      '-signature',
      '${dir.path}/sig',
      '${dir.path}/msg',
    ]);
    return verify.exitCode == 0;
  } finally {
    dir.deleteSync(recursive: true);
  }
}

void main() {
  test('a new key does not exist until generated', () async {
    final key = testBankingKey();
    expect(await key.exists(), isFalse);
    await key.generate();
    expect(await key.exists(), isTrue);
    await key.delete();
    expect(await key.exists(), isFalse);
  });

  test('the certificate holds the public key that verifies sign()', () async {
    final key = testBankingKey();
    await key.generate();
    final message = utf8.encode('header.payload');

    final signature = await key.sign(message);

    final pem = await key.certificatePem();
    expect(pem, startsWith('-----BEGIN CERTIFICATE-----'));
    expect(await _verifies(pem, message, signature), isTrue);
    expect(await _verifies(pem, utf8.encode('tampered'), signature), isFalse);
  });

  test('the certificate never contains the private key', () async {
    final key = testBankingKey();
    await key.generate();
    expect(await key.certificatePem(), isNot(contains('PRIVATE KEY')));
  });

  test('a refused authentication makes sign fail with AuthDenied', () async {
    final key = testBankingKey(authAccepted: false);
    await key.generate();
    await expectLater(key.sign([1, 2, 3]), throwsA(isA<AuthDenied>()));
  });

  test('an invalidated key fails with KeyInvalidated', () async {
    final key = testBankingKey();
    await key.generate();
    key.invalidate();
    await expectLater(key.sign([1, 2, 3]), throwsA(isA<KeyInvalidated>()));
    await expectLater(key.exists(), throwsA(isA<KeyInvalidated>()));
  });
}
