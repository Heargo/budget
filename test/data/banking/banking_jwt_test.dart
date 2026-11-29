import 'dart:convert';
import 'dart:io';

import 'package:budget/data/banking/banking_jwt.dart';
import 'package:budget/domain/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/keys/test_keys.dart';
import '../../helpers/bank_access_setup.dart';

Map<String, dynamic> _part(String jwt, int i) => jsonDecode(
  utf8.decode(base64Url.decode(base64Url.normalize(jwt.split('.')[i]))),
) as Map<String, dynamic>;

/// Verifies the RS256 signature of [jwt] with the system openssl, against the
/// public key of the test certificate.
Future<bool> _verifies(String jwt) async {
  final parts = jwt.split('.');
  final dir = Directory.systemTemp.createTempSync('banking_jwt_test');
  try {
    File('${dir.path}/cert.pem').writeAsStringSync(testCertificatePem);
    File('${dir.path}/msg').writeAsStringSync('${parts[0]}.${parts[1]}');
    File('${dir.path}/sig')
        .writeAsBytesSync(base64Url.decode(base64Url.normalize(parts[2])));
    final pub = await Process.run('openssl', [
      'x509',
      '-in',
      '${dir.path}/cert.pem',
      '-pubkey',
      '-noout',
    ]);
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
  // 2026-11-27 10:00 UTC.
  final clock = FixedClock(DateTime.utc(2026, 11, 27, 10));

  test(
    'the header carries alg RS256, typ JWT and the application id as kid',
    () async {
      final jwt = await buildBankingJwt(
        key: testBankingKey(),
        applicationId: testApplicationId,
        clock: clock,
      );

      expect(jwt.split('.'), hasLength(3));
      expect(_part(jwt, 0), {
        'alg': 'RS256',
        'typ': 'JWT',
        'kid': testApplicationId,
      });
    },
  );

  test('the claims name Enable Banking and last at most one hour', () async {
    final jwt = await buildBankingJwt(
      key: testBankingKey(),
      applicationId: testApplicationId,
      clock: clock,
    );

    final claims = _part(jwt, 1);
    expect(claims['iss'], 'enablebanking.com');
    expect(claims['aud'], 'api.enablebanking.com');
    expect(claims['iat'], 1795773600);
    expect(claims['exp'], greaterThan(1795773600));
    expect(claims['exp'], lessThanOrEqualTo(1795773600 + 3600));
  });

  test('the parts are base64url without padding', () async {
    final jwt = await buildBankingJwt(
      key: testBankingKey(),
      applicationId: testApplicationId,
      clock: clock,
    );

    expect(
      jwt,
      matches(RegExp(r'^[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$')),
    );
  });

  test('the signature verifies with the public key of the test key', () async {
    final jwt = await buildBankingJwt(
      key: testBankingKey(),
      applicationId: testApplicationId,
      clock: clock,
    );

    expect(await _verifies(jwt), isTrue);
    final tampered = jwt.replaceFirst(RegExp(r'\.[^.]+\.'), '.e30.');
    expect(await _verifies(tampered), isFalse);
  });
}
