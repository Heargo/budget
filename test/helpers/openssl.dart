import 'dart:convert';
import 'dart:io';

/// Runs [body] in a temporary directory that is removed afterwards.
Future<T> _inTempDir<T>(Future<T> Function(Directory dir) body) async {
  final dir = Directory.systemTemp.createTempSync('budget_openssl');
  try {
    return await body(dir);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<String> _run(List<String> args) async {
  final r = await Process.run('openssl', args, stdoutEncoding: utf8);
  if (r.exitCode != 0) throw StateError('openssl ${args.first}: ${r.stderr}');
  return r.stdout as String;
}

/// The public key (PEM) of [certificatePem], read by the system openssl.
Future<String> opensslPublicKey(String certificatePem) => _inTempDir((dir) {
  File('${dir.path}/cert.pem').writeAsStringSync(certificatePem);
  return _run(['x509', '-in', '${dir.path}/cert.pem', '-pubkey', '-noout']);
});

/// Whether [signature] (SHA-256, PKCS#1 v1.5) of [message] verifies against
/// the public key of [certificatePem].
Future<bool> opensslVerifies(
  String certificatePem,
  List<int> message,
  List<int> signature,
) => _inTempDir((dir) async {
  File('${dir.path}/msg').writeAsBytesSync(message);
  File('${dir.path}/sig').writeAsBytesSync(signature);
  File('${dir.path}/pub.pem')
      .writeAsStringSync(await opensslPublicKey(certificatePem));
  final r = await Process.run('openssl', [
    'dgst',
    '-sha256',
    '-verify',
    '${dir.path}/pub.pem',
    '-signature',
    '${dir.path}/sig',
    '${dir.path}/msg',
  ]);
  return r.exitCode == 0;
});

/// Signs [message] with the PKCS#8 DER private key [pkcs8].
Future<List<int>> opensslSign(List<int> pkcs8, List<int> message) =>
    _inTempDir((dir) async {
      File('${dir.path}/key.der').writeAsBytesSync(pkcs8);
      File('${dir.path}/msg').writeAsBytesSync(message);
      await _run([
        'pkcs8',
        '-inform',
        'DER',
        '-nocrypt',
        '-in',
        '${dir.path}/key.der',
        '-out',
        '${dir.path}/key.pem',
      ]);
      await _run([
        'dgst',
        '-sha256',
        '-sign',
        '${dir.path}/key.pem',
        '-out',
        '${dir.path}/sig',
        '${dir.path}/msg',
      ]);
      return File('${dir.path}/sig').readAsBytesSync();
    });

/// Whether [certificatePem] parses, holds a 2048-bit RSA key and is signed by
/// its own key (openssl verify against itself).
Future<bool> opensslIsSelfSignedRsa2048(String certificatePem) =>
    _inTempDir((dir) async {
      final file = '${dir.path}/cert.pem';
      File(file).writeAsStringSync(certificatePem);
      final text = await _run(['x509', '-in', file, '-noout', '-text']);
      if (!text.contains('Public-Key: (2048 bit)') ||
          !text.contains('rsaEncryption')) {
        return false;
      }
      final r = await Process.run('openssl', ['verify', '-CAfile', file, file]);
      return r.exitCode == 0;
    });
