import 'package:flutter/services.dart';

import '../../domain/banking_key.dart';

/// [BankingKey] on the Android Keystore through the Kotlin platform channel
/// (`BankingKeyChannel`). The private key is never exported.
class AndroidBankingKey implements BankingKey {
  const AndroidBankingKey();

  static const _channel = MethodChannel('dev.budget/banking_key');

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      switch (e.code) {
        case 'auth_denied':
          throw const AuthDenied();
        case 'key_invalidated':
          throw const KeyInvalidated();
      }
      rethrow;
    }
  }

  Future<T> _required<T>(String method, [Object? arguments]) async {
    final value = await _call<T>(method, arguments);
    if (value == null) {
      throw PlatformException(code: 'null_response', message: method);
    }
    return value;
  }

  @override
  Future<bool> exists() => _required<bool>('exists');

  @override
  Future<void> generate() => _call<void>('generate');

  @override
  Future<void> importKey(List<int> pkcs8, String certificatePem) async {
    final copy = Uint8List.fromList(pkcs8);
    try {
      await _call<void>('importKey', {
        'pkcs8': copy,
        'certificate': certificatePem,
      });
    } finally {
      // The key must not linger in memory once it is in the Keystore.
      copy.fillRange(0, copy.length, 0);
    }
  }

  @override
  Future<String> certificatePem() => _required<String>('certificatePem');

  @override
  Future<List<int>> sign(List<int> bytes) =>
      _required<Uint8List>('sign', Uint8List.fromList(bytes));

  @override
  Future<void> delete() => _call<void>('delete');
}
