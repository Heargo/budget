import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';
import 'package:pointycastle/asn1.dart';

/// Identity of this phone: id and persistent self-signed certificate.
///
/// Generated once, kept with [serialize] (it holds the private key: secure
/// storage only) and read back with [LinkIdentity.restore].
class LinkIdentity {
  LinkIdentity._({
    required this.id,
    required this.certificatePem,
    required this.privateKeyPem,
  }) : fingerprint = fingerprintOfPem(certificatePem);

  final String id;
  final String certificatePem;
  final String privateKeyPem;

  /// SHA-256 (hexadecimal) of the DER certificate.
  final String fingerprint;

  static LinkIdentity generate() {
    final pair = CryptoUtils.generateEcKeyPair();
    final privateKey = pair.privateKey as ECPrivateKey;
    final publicKey = pair.publicKey as ECPublicKey;
    final id = _randomId();
    final csr = X509Utils.generateEccCsrPem(
      {'CN': 'budget-$id'},
      privateKey,
      publicKey,
    );
    return LinkIdentity._(
      id: id,
      certificatePem: X509Utils.generateSelfSignedCertificate(
        privateKey,
        csr,
        365 * 20,
        serialNumber: BigInt.parse(_randomId(), radix: 16).toString(),
      ),
      privateKeyPem: CryptoUtils.encodePrivateEcdsaKeyToPkcs8(privateKey),
    );
  }

  factory LinkIdentity.restore(String serialized) {
    final json = jsonDecode(serialized) as Map<String, dynamic>;
    return LinkIdentity._(
      id: json['id'] as String,
      certificatePem: json['cert'] as String,
      privateKeyPem: json['key'] as String,
    );
  }

  String serialize() =>
      jsonEncode({'id': id, 'cert': certificatePem, 'key': privateKeyPem});

  /// TLS context presenting this certificate and trusting no authority.
  SecurityContext securityContext() => SecurityContext(withTrustedRoots: false)
    ..useCertificateChainBytes(utf8.encode(certificatePem))
    ..usePrivateKeyBytes(utf8.encode(privateKeyPem));

  /// ECDSA signature (SHA-256, DER in base64) of [data] with the certificate key.
  String sign(List<int> data) {
    final key = CryptoUtils.ecPrivateKeyFromPem(privateKeyPem);
    final signature = CryptoUtils.ecSign(
      key,
      Uint8List.fromList(data),
      algorithmName: 'SHA-256/ECDSA',
    );
    return CryptoUtils.ecSignatureToBase64(signature);
  }

  /// Checks a [sign] signature with the public key of [certificatePem].
  static bool verify(String certificatePem, List<int> data, String signature) {
    try {
      final der = CryptoUtils.getBytesFromPEMString(certificatePem);
      final tbs =
          (ASN1Parser(der).nextObject() as ASN1Sequence).elements![0]
              as ASN1Sequence;
      // Version, serial, algorithm, issuer, validity, subject, then the key.
      final publicKey = CryptoUtils.ecPublicKeyFromDerBytes(
        tbs.elements![6].encodedBytes!,
      );
      return CryptoUtils.ecVerify(
        publicKey,
        Uint8List.fromList(data),
        CryptoUtils.ecSignatureFromBase64(signature),
        algorithm: 'SHA-256/ECDSA',
      );
    } on Object {
      // Malformed signature or certificate: not valid.
      return false;
    }
  }

  static String fingerprintOf(List<int> der) => sha256.convert(der).toString();

  static String fingerprintOfPem(String pem) =>
      fingerprintOf(CryptoUtils.getBytesFromPEMString(pem));

  /// Random hexadecimal number for the pairing exchange.
  static String randomNonce() => _randomId() + _randomId();

  static String _randomId() {
    final random = Random.secure();
    return List.generate(
      8,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
