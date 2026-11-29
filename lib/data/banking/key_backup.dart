import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';

import '../../domain/budget_error.dart';

/// PBKDF2 iterations of a production backup (OWASP 2023 for HMAC-SHA256).
const defaultKeyBackupIterations = 600000;

/// Fewest PBKDF2 iterations accepted when opening a backup.
const defaultMinKeyBackupIterations = 100000;

const _backupFormat = 'budget-banking-key';
const _kdfName = 'PBKDF2-HMAC-SHA256';
const _cipherName = 'AES-256-GCM';
const _maxIterations = 10000000;

/// A private key (PKCS#8 DER) and its self-signed certificate. It lives in
/// memory only long enough to be saved and imported into the Keystore.
class BankingKeyMaterial {
  BankingKeyMaterial({required this.pkcs8, required this.certificatePem});

  final Uint8List pkcs8;
  final String certificatePem;

  /// Overwrites the clear key bytes; the material is unusable afterwards.
  void wipe() => pkcs8.fillRange(0, pkcs8.length, 0);
}

// ---------------------------------------------------------------- generation

/// A fresh RSA 2048 key and a self-signed X.509 certificate, computed in an
/// isolate so the UI thread stays free.
Future<BankingKeyMaterial> generateBankingKeyMaterial() async {
  final (pkcs8, certificate) = await Isolate.run(_generateInIsolate);
  return BankingKeyMaterial(pkcs8: pkcs8, certificatePem: certificate);
}

(Uint8List, String) _generateInIsolate() {
  final seed = Random.secure();
  final random = FortunaRandom()
    ..seed(
      KeyParameter(
        Uint8List.fromList(List.generate(32, (_) => seed.nextInt(256))),
      ),
    );
  final generator = RSAKeyGenerator()
    ..init(
      ParametersWithRandom(
        RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
        random,
      ),
    );
  final pair = generator.generateKeyPair();
  final priv = pair.privateKey;
  final pub = pair.publicKey;
  final p = priv.p!;
  final q = priv.q!;
  final d = priv.privateExponent!;
  final parts = _RsaParts(
    n: priv.modulus!,
    e: pub.publicExponent!,
    d: d,
    p: p,
    q: q,
  );
  final pkcs1 = _pkcs1Der(parts);
  return (_wrapPkcs8(pkcs1), _selfSignedCertificate(parts, random));
}

class _RsaParts {
  const _RsaParts({
    required this.n,
    required this.e,
    required this.d,
    required this.p,
    required this.q,
  });

  final BigInt n;
  final BigInt e;
  final BigInt d;
  final BigInt p;
  final BigInt q;
}

Uint8List _pkcs1Der(_RsaParts k) => _seq([
  _int(BigInt.zero),
  _int(k.n),
  _int(k.e),
  _int(k.d),
  _int(k.p),
  _int(k.q),
  _int(k.d % (k.p - BigInt.one)),
  _int(k.d % (k.q - BigInt.one)),
  _int(k.q.modInverse(k.p)),
]);

// Parses PKCS#1 RSAPrivateKey DER; throws on anything else.
_RsaParts _parsePkcs1(Uint8List der) {
  final seq = ASN1Parser(der).nextObject() as ASN1Sequence;
  final items = seq.elements!;
  if (items.length < 9) throw const FormatException('not an RSA key');
  BigInt at(int i) => (items[i] as ASN1Integer).integer!;
  if (at(0) != BigInt.zero) throw const FormatException('version');
  return _RsaParts(n: at(1), e: at(2), d: at(3), p: at(4), q: at(5));
}

/// The RSA parts of a PKCS#8 DER key; throws when it is not RSA.
_RsaParts _parsePkcs8(Uint8List der) {
  final seq = ASN1Parser(der).nextObject() as ASN1Sequence;
  final items = seq.elements!;
  final algorithm = items[1] as ASN1Sequence;
  final oid = algorithm.elements![0] as ASN1ObjectIdentifier;
  if (oid.objectIdentifierAsString != _rsaEncryptionOid) {
    throw const FormatException('not RSA');
  }
  return _parsePkcs1((items[2] as ASN1OctetString).valueBytes!);
}

/// The RSA private key held by the PKCS#8 DER [pkcs8]; throws
/// [InvalidKeyFile] when it is not an RSA key.
RSAPrivateKey rsaPrivateKeyFromPkcs8(Uint8List pkcs8) {
  try {
    final k = _parsePkcs8(pkcs8);
    return RSAPrivateKey(k.n, k.d, k.p, k.q);
  } on Object {
    throw const InvalidKeyFile();
  }
}

// ------------------------------------------------------------------- backup

/// The JSON backup file: the key and certificate encrypted with a key derived
/// from [passphrase] (PBKDF2-HMAC-SHA256, AES-256-GCM). PBKDF2 runs in an
/// isolate.
Future<Uint8List> encryptKeyBackup(
  BankingKeyMaterial material,
  String passphrase, {
  int iterations = defaultKeyBackupIterations,
}) async {
  final rng = Random.secure();
  Uint8List randomBytes(int n) =>
      Uint8List.fromList(List.generate(n, (_) => rng.nextInt(256)));
  final salt = randomBytes(16);
  final nonce = randomBytes(12);
  final plain = Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'pkcs8': base64.encode(material.pkcs8),
        'certificate': material.certificatePem,
      }),
    ),
  );
  final phrase = Uint8List.fromList(utf8.encode(passphrase));
  final ciphertext = await Isolate.run(
    () => _encrypt(phrase, salt, iterations, nonce, plain),
  );
  plain.fillRange(0, plain.length, 0);
  return Uint8List.fromList(
    utf8.encode(
      const JsonEncoder.withIndent('  ').convert({
        'format': _backupFormat,
        'version': 1,
        'kdf': {
          'name': _kdfName,
          'salt': base64.encode(salt),
          'iterations': iterations,
        },
        'cipher': {'name': _cipherName, 'nonce': base64.encode(nonce)},
        'ciphertext': base64.encode(ciphertext),
      }),
    ),
  );
}

Uint8List _deriveKey(Uint8List phrase, Uint8List salt, int iterations) {
  final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
    ..init(Pbkdf2Parameters(salt, iterations, 32));
  final key = derivator.process(phrase);
  phrase.fillRange(0, phrase.length, 0);
  return key;
}

GCMBlockCipher _gcm(bool encrypt, Uint8List key, Uint8List nonce) =>
    GCMBlockCipher(AESEngine())..init(
      encrypt,
      AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)),
    );

Uint8List _encrypt(
  Uint8List phrase,
  Uint8List salt,
  int iterations,
  Uint8List nonce,
  Uint8List plain,
) {
  final key = _deriveKey(phrase, salt, iterations);
  try {
    return _gcm(true, key, nonce).process(plain);
  } finally {
    key.fillRange(0, key.length, 0);
  }
}

/// The plain text, or null when the tag does not match (wrong passphrase).
Uint8List? _decrypt(
  Uint8List phrase,
  Uint8List salt,
  int iterations,
  Uint8List nonce,
  Uint8List ciphertext,
) {
  final key = _deriveKey(phrase, salt, iterations);
  try {
    return _gcm(false, key, nonce).process(ciphertext);
  } on Object {
    // Wrong passphrase, or a ciphertext too short to hold the GCM tag.
    return null;
  } finally {
    key.fillRange(0, key.length, 0);
  }
}

/// Opens a backup file. [WrongPassphrase] when the passphrase is wrong (or
/// the ciphertext was altered), [InvalidKeyFile] when it is not a backup.
Future<BankingKeyMaterial> decryptKeyBackup(
  List<int> bytes,
  String passphrase, {
  int minIterations = defaultMinKeyBackupIterations,
}) async {
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List ciphertext;
  final int iterations;
  try {
    final json = _backupJson(bytes);
    if (json == null) throw const InvalidKeyFile();
    final kdf = json['kdf']! as Map<String, dynamic>;
    final cipher = json['cipher']! as Map<String, dynamic>;
    if (kdf['name'] != _kdfName || cipher['name'] != _cipherName) {
      throw const InvalidKeyFile();
    }
    salt = base64.decode(kdf['salt']! as String);
    nonce = base64.decode(cipher['nonce']! as String);
    ciphertext = base64.decode(json['ciphertext']! as String);
    iterations = kdf['iterations']! as int;
    if (iterations < minIterations ||
        iterations > _maxIterations ||
        nonce.length != 12) {
      throw const InvalidKeyFile();
    }
  } on InvalidKeyFile {
    rethrow;
  } on Object {
    throw const InvalidKeyFile();
  }
  final phrase = Uint8List.fromList(utf8.encode(passphrase));
  final Uint8List? plain;
  try {
    plain = await Isolate.run(
      () => _decrypt(phrase, salt, iterations, nonce, ciphertext),
    );
  } on Object {
    throw const WrongPassphrase();
  }
  if (plain == null) throw const WrongPassphrase();
  try {
    final inner = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    final pkcs8 = base64.decode(inner['pkcs8']! as String);
    final certificate = inner['certificate']! as String;
    final key = rsaPrivateKeyFromPkcs8(pkcs8);
    if (!_certificateHoldsModulus(certificate, key.modulus!)) {
      throw const InvalidKeyFile();
    }
    return BankingKeyMaterial(pkcs8: pkcs8, certificatePem: certificate);
  } on Object {
    throw const InvalidKeyFile();
  } finally {
    plain.fillRange(0, plain.length, 0);
  }
}

/// Whether the certificate's DER holds the public modulus [n].
bool _certificateHoldsModulus(String certificatePem, BigInt n) {
  final body = certificatePem
      .replaceAll(RegExp(r'-----[A-Z ]+-----'), '')
      .replaceAll(RegExp(r'\s'), '');
  final der = base64.decode(body);
  final needle = _int(n);
  for (var i = 0; i + needle.length <= der.length; i++) {
    var match = true;
    for (var j = 0; j < needle.length && match; j++) {
      match = der[i + j] == needle[j];
    }
    if (match) return true;
  }
  return false;
}

/// `budget-banking-key-2026-11-27.json`.
String keyBackupFileName(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'budget-banking-key-${date.year}-${two(date.month)}-${two(date.day)}'
      '.json';
}

// --------------------------------------------------------------- file kinds

/// What a chosen file looks like.
enum KeyFileKind { backup, pem, invalid }

Map<String, dynamic>? _backupJson(List<int> bytes) {
  try {
    final decoded = jsonDecode(utf8.decode(bytes));
    if (decoded is Map<String, dynamic> && decoded['format'] == _backupFormat) {
      return decoded;
    }
  } on FormatException {
    // Not JSON: handled by the caller.
  }
  return null;
}

final _pemBlock = RegExp(
  r'-----BEGIN (RSA )?PRIVATE KEY-----([\s\S]*?)-----END \1PRIVATE KEY-----',
);

KeyFileKind detectKeyFile(List<int> bytes) {
  if (_backupJson(bytes) != null) return KeyFileKind.backup;
  try {
    if (_pemBlock.hasMatch(utf8.decode(bytes))) return KeyFileKind.pem;
  } on FormatException {
    // Binary file.
  }
  return KeyFileKind.invalid;
}

/// An unencrypted RSA private key, PKCS#8 (`BEGIN PRIVATE KEY`) or PKCS#1
/// (`BEGIN RSA PRIVATE KEY`), with a rebuilt self-signed certificate.
BankingKeyMaterial readPrivateKeyPem(String pem) {
  try {
    final match = _pemBlock.firstMatch(pem);
    if (match == null) throw const InvalidKeyFile();
    final der = base64.decode(match.group(2)!.replaceAll(RegExp(r'\s'), ''));
    final isPkcs1 = match.group(1) != null;
    final parts = isPkcs1 ? _parsePkcs1(der) : _parsePkcs8(der);
    final random = FortunaRandom()..seed(KeyParameter(_secureSeed()));
    return BankingKeyMaterial(
      pkcs8: isPkcs1 ? _wrapPkcs8(der) : der,
      certificatePem: _selfSignedCertificate(parts, random),
    );
  } on InvalidKeyFile {
    rethrow;
  } on Object {
    throw const InvalidKeyFile();
  }
}

Uint8List _secureSeed() {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(32, (_) => r.nextInt(256)));
}

// ---------------------------------------------------------------------- DER

const _rsaEncryptionOid = '1.2.840.113549.1.1.1';
const _sha256WithRsaOid = '1.2.840.113549.1.1.11';
const _commonNameOid = '2.5.4.3';

Uint8List _tlv(int tag, List<int> content) {
  final len = content.length;
  final header = <int>[tag];
  if (len < 128) {
    header.add(len);
  } else {
    final bytes = <int>[];
    for (var v = len; v > 0; v >>= 8) {
      bytes.insert(0, v & 0xff);
    }
    header
      ..add(0x80 | bytes.length)
      ..addAll(bytes);
  }
  return Uint8List.fromList([...header, ...content]);
}

Uint8List _seq(List<List<int>> items) =>
    _tlv(0x30, [for (final i in items) ...i]);

Uint8List _int(BigInt value) {
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) hex = '0$hex';
  final bytes = <int>[
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
  if (bytes.first & 0x80 != 0) bytes.insert(0, 0);
  return _tlv(0x02, bytes);
}

Uint8List _oid(String dotted) {
  final parts = dotted.split('.').map(int.parse).toList();
  final bytes = <int>[parts[0] * 40 + parts[1]];
  for (final part in parts.skip(2)) {
    final chunk = <int>[part & 0x7f];
    for (var v = part >> 7; v > 0; v >>= 7) {
      chunk.insert(0, 0x80 | (v & 0x7f));
    }
    bytes.addAll(chunk);
  }
  return _tlv(0x06, bytes);
}

Uint8List _algorithm(String oid) => _seq([_oid(oid), _tlv(0x05, const [])]);

Uint8List _bitString(List<int> bytes) => _tlv(0x03, [0, ...bytes]);

Uint8List _wrapPkcs8(Uint8List pkcs1) =>
    _seq([_int(BigInt.zero), _algorithm(_rsaEncryptionOid), _tlv(0x04, pkcs1)]);

Uint8List _name() => _seq([
  _tlv(0x31, _seq([_oid(_commonNameOid), _tlv(0x0c, utf8.encode('budget'))])),
]);

/// The validity is fixed (the Clock is not available in the data layer and the
/// certificate only carries a public key): 2020-01-01 to 2120-01-01.
Uint8List _validity() => _seq([
  _tlv(0x17, ascii.encode('200101000000Z')),
  _tlv(0x18, ascii.encode('21200101000000Z')),
]);

String _selfSignedCertificate(_RsaParts k, SecureRandom random) {
  final publicKey = _seq([_int(k.n), _int(k.e)]);
  final serial = BigInt.parse(
    List.generate(
      16,
      (_) => random.nextUint8().toRadixString(16).padLeft(2, '0'),
    ).join(),
    radix: 16,
  );
  final tbs = _seq([
    _tlv(0xa0, _int(BigInt.two)),
    _int(serial == BigInt.zero ? BigInt.one : serial),
    _algorithm(_sha256WithRsaOid),
    _name(),
    _validity(),
    _name(),
    _seq([_algorithm(_rsaEncryptionOid), _bitString(publicKey)]),
  ]);
  final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
    ..init(
      true,
      PrivateKeyParameter<RSAPrivateKey>(RSAPrivateKey(k.n, k.d, k.p, k.q)),
    );
  final signature = signer.generateSignature(tbs).bytes;
  final der = _seq([tbs, _algorithm(_sha256WithRsaOid), _bitString(signature)]);
  final body = base64.encode(der);
  final lines = [
    for (var i = 0; i < body.length; i += 64)
      body.substring(i, min(i + 64, body.length)),
  ];
  return '-----BEGIN CERTIFICATE-----\n${lines.join('\n')}\n'
      '-----END CERTIFICATE-----\n';
}
