import 'budget_error.dart';

export 'budget_error.dart' show AuthDenied, KeyInvalidated;

/// The Enable Banking signing key. Once in the store the private key never
/// leaves it: the only way to use it is [sign].
abstract interface class BankingKey {
  /// Whether a key exists. Throws [KeyInvalidated] when the store dropped it.
  Future<bool> exists();

  /// Creates the key pair, replacing any previous one.
  Future<void> generate();

  /// Imports a key made elsewhere (PKCS#8 DER) with its certificate (PEM),
  /// replacing any previous one. The key is then used through [sign] only.
  Future<void> importKey(List<int> pkcs8, String certificatePem);

  /// The self-signed certificate of the public key, PEM encoded.
  Future<String> certificatePem();

  /// SHA-256 with RSA PKCS#1 v1.5 signature of [bytes], after the user
  /// authenticated. Throws [AuthDenied] or [KeyInvalidated].
  Future<List<int>> sign(List<int> bytes);

  Future<void> delete();
}
