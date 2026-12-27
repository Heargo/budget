/// What this phone remembers of the account it shares. Never part of a backup.
class Share {
  const Share({required this.accountId, required this.data});

  final String accountId;

  /// Role, agreed state, offer, disagreements, associated categories and
  /// received bank links, as JSON.
  final Map<String, Object?> data;
}

/// Persistence of the one shared account.
abstract interface class SharingRepository {
  Future<Share?> read();

  /// Replaces the share.
  Future<void> write(Share share);

  Future<void> clear();

  /// Gives [at] to the records of the shared account written since the last
  /// call.
  Future<void> dateTouched(DateTime at);

  /// Record → date of its last write, of those written since
  /// [forgetTouched].
  Future<Map<String, String>> touched();

  Future<void> forgetTouched();

  /// Emits after every write that may change what the share screen shows.
  Stream<void> get changes;

  /// Gives the operation [from] the identifier [to].
  Future<void> renameOperation(String from, String to);

  /// Replaces the persons of operations and payments, all at once.
  Future<void> relabelPersons(Map<String, String> persons);

  /// Runs [action] atomically.
  Future<T> inTransaction<T>(Future<T> Function() action);
}
