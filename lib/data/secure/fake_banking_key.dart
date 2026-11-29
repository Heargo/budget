import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/asn1.dart';
import 'package:pointycastle/export.dart';

import '../../domain/banking_key.dart';
import '../banking/key_backup.dart';

/// In-memory [BankingKey] for tests and E2E, signing with a fixture RSA key.
class FakeBankingKey implements BankingKey {
  FakeBankingKey({
    required this.privateKeyPem,
    required String certificatePem,
    this.authAccepted = true,
  }) : _certificate = certificatePem;

  final String privateKeyPem;
  String _certificate;
  RSAPrivateKey? _imported;
  bool authAccepted;

  /// Makes [importKey] fail, leaving the previous key untouched.
  bool failImport = false;

  bool _exists = false;
  bool _invalidated = false;

  /// How many times [generate] was called.
  int generateCount = 0;

  /// Simulates the Keystore dropping the key.
  void invalidate() => _invalidated = true;

  void _check() {
    if (_invalidated) throw const KeyInvalidated();
  }

  @override
  Future<bool> exists() async {
    _check();
    return _exists;
  }

  @override
  Future<void> generate() async {
    _exists = true;
    _invalidated = false;
    generateCount++;
  }

  @override
  Future<void> importKey(List<int> pkcs8, String certificatePem) async {
    if (failImport) throw StateError('import failed');
    _imported = rsaPrivateKeyFromPkcs8(Uint8List.fromList(pkcs8));
    _certificate = certificatePem;
    _exists = true;
    _invalidated = false;
  }

  @override
  Future<String> certificatePem() async {
    _check();
    return _certificate;
  }

  @override
  Future<List<int>> sign(List<int> bytes) async {
    _check();
    if (!authAccepted) throw const AuthDenied();
    final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
      ..init(
        true,
        PrivateKeyParameter<RSAPrivateKey>(_imported ?? _privateKey()),
      );
    return signer.generateSignature(Uint8List.fromList(bytes)).bytes;
  }

  @override
  Future<void> delete() async {
    _exists = false;
  }

  RSAPrivateKey _privateKey() {
    final body = privateKeyPem
        .split('\n')
        .where((l) => !l.startsWith('-----'))
        .join();
    final pkcs8 = ASN1Parser(base64.decode(body)).nextObject() as ASN1Sequence;
    final octets = pkcs8.elements![2] as ASN1OctetString;
    final rsa = ASN1Parser(octets.valueBytes!).nextObject() as ASN1Sequence;
    BigInt int_(int i) => (rsa.elements![i] as ASN1Integer).integer!;
    return RSAPrivateKey(int_(1), int_(3), int_(4), int_(5));
  }
}
