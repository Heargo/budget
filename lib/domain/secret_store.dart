/// Names of the stored secrets.
abstract final class SecretKeys {
  static const applicationId = 'enable_banking.application_id';
}

/// Encrypted key-value storage for secrets.
abstract interface class SecretStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// Whether [value] is a UUID (the format of an Enable Banking application id).
bool isValidApplicationId(String value) => _uuid.hasMatch(value.trim());
