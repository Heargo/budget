import 'package:budget/domain/banking_key.dart';
import 'package:flutter/services.dart';

/// The code the failing key reports, as the Kotlin channel would.
const failingKeyCode = 'KEYSTORE_FAILURE';

/// The (sensitive-looking) detail that must never reach the journal.
const failingKeyDetail = 'secret keystore detail 9f8e7d';

/// A [BankingKey] whose channel fails on signing with a [PlatformException].
class PlatformFailingKey implements BankingKey {
  @override
  Future<bool> exists() async => true;

  @override
  Future<void> generate() async {}

  @override
  Future<void> importKey(List<int> pkcs8, String certificatePem) async {}

  @override
  Future<String> certificatePem() async => '';

  @override
  Future<List<int>> sign(List<int> bytes) => Future.error(
    PlatformException(code: failingKeyCode, message: failingKeyDetail),
  );

  @override
  Future<void> delete() async {}
}
