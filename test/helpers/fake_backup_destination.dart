import 'dart:async';

import 'package:budget/domain/backup_destination.dart';

/// The folder [FakeBackupDestination] hands back when "picked".
const testBackupFolder = BackupFolder(
  uri: 'content://tree/documents-budget',
  name: 'Documents/Budget',
);

/// In-memory [BackupDestination]: files live in [files], failures and blocking
/// are switched on by the test.
class FakeBackupDestination implements BackupDestination {
  FakeBackupDestination({
    this.pickResult = testBackupFolder,
    this.writeError,
    Map<String, List<int>>? files,
  }) : files = files ?? {};

  /// What [pickFolder] answers: null simulates a cancelled picker.
  BackupFolder? pickResult;

  /// Thrown by [write] when set (lost permission, disk full...).
  Object? writeError;

  /// The folder content: file name to bytes.
  final Map<String, List<int>> files;

  /// Names given to [write], in order (a rewrite of a name appears again).
  final List<String> writes = [];

  /// Names given to [delete], in order.
  final List<String> deleted = [];

  /// Number of [pickFolder] calls.
  int pickCount = 0;

  Completer<void>? _gate;

  /// From now on [write] waits for [release] before doing anything.
  void block() => _gate = Completer<void>();

  /// Lets the blocked writes go on.
  void release() {
    final gate = _gate;
    _gate = null;
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  @override
  Future<BackupFolder?> pickFolder() async {
    pickCount++;
    return pickResult;
  }

  @override
  Future<void> write(
    BackupFolder folder, {
    required String name,
    required List<int> bytes,
  }) async {
    await _gate?.future;
    final error = writeError;
    if (error != null) throw error;
    writes.add(name);
    files[name] = bytes;
  }

  @override
  Future<List<String>> listAutoBackups(BackupFolder folder) async => [
    for (final name in files.keys)
      if (name.startsWith('budget-auto-') && name.endsWith('.json')) name,
  ];

  @override
  Future<void> delete(BackupFolder folder, String name) async {
    deleted.add(name);
    files.remove(name);
  }
}
