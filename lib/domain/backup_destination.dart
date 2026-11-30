/// A folder chosen by the user to receive automatic backups.
class BackupFolder {
  const BackupFolder({required this.uri, required this.name});

  /// Opaque, device-specific address (a `content://` tree URI on Android).
  final String uri;

  /// What the user sees: "Documents/Budget".
  final String name;
}

/// Where automatic backups go, behind a boundary so tests never touch the
/// system folder picker or storage.
abstract interface class BackupDestination {
  /// Lets the user choose a folder; null when cancelled.
  Future<BackupFolder?> pickFolder();

  /// Writes [bytes] as [name] in [folder], replacing a file of that name.
  /// Throws `BackupFolderNotFound` when the folder is no longer reachable.
  Future<void> write(
    BackupFolder folder, {
    required String name,
    required List<int> bytes,
  });

  /// The names of the `budget-auto-*.json` files in [folder].
  Future<List<String>> listAutoBackups(BackupFolder folder);

  /// Deletes the file [name] from [folder].
  Future<void> delete(BackupFolder folder, String name);
}
