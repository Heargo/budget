/// Names of the stored secrets.
abstract final class SecretKeys {
  static const applicationId = 'enable_banking.application_id';
  static const sessionId = 'enable_banking.session_id';

  /// End of the consent, ISO 8601 UTC.
  static const sessionValidUntil = 'enable_banking.session_valid_until';

  /// The bank of the session, to renew the consent on the same one.
  static const bankName = 'enable_banking.bank_name';
  static const bankCountry = 'enable_banking.bank_country';

  /// The bank's maximum consent validity, in seconds, for the renewal.
  static const bankMaxConsentSeconds = 'enable_banking.bank_max_consent';

  /// JSON object: bank account `uid` → app account id.
  static const linkedAccounts = 'enable_banking.linked_accounts';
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
