import '../../domain/secret_store.dart';

/// [SecretStore] kept in memory: used off Android (Linux desktop, demo),
/// where there is no Keystore and nothing is persisted.
class MemorySecretStore implements SecretStore {
  final Map<String, String> _values = {};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}
