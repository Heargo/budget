import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';

import '../../domain/backup/auto_backup.dart';
import '../../domain/backup_destination.dart';
import '../../domain/budget_error.dart';

/// [BackupDestination] on the real system: a Storage Access Framework folder
/// on Android, a plain local folder elsewhere (Linux desktop, for `just run`).
class SystemBackupDestination implements BackupDestination {
  SystemBackupDestination({BackupDestination? delegate})
    : _delegate =
          delegate ??
          (defaultTargetPlatform == TargetPlatform.android
              ? const SafBackupDestination()
              : const LocalFolderBackupDestination());

  final BackupDestination _delegate;

  @override
  Future<BackupFolder?> pickFolder() => _delegate.pickFolder();

  @override
  Future<void> write(
    BackupFolder folder, {
    required String name,
    required List<int> bytes,
  }) => _delegate.write(folder, name: name, bytes: bytes);

  @override
  Future<List<String>> listAutoBackups(BackupFolder folder) =>
      _delegate.listAutoBackups(folder);

  @override
  Future<void> delete(BackupFolder folder, String name) =>
      _delegate.delete(folder, name);
}

/// Android folder chosen with `ACTION_OPEN_DOCUMENT_TREE`, kept by a persistable
/// permission and written through `DocumentsContract` (Kotlin `BackupFolderChannel`).
class SafBackupDestination implements BackupDestination {
  const SafBackupDestination();

  static const _channel = MethodChannel('dev.budget/backup_folder');

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (e) {
      if (e.code == 'folder_not_found') throw const BackupFolderNotFound();
      rethrow;
    }
  }

  @override
  Future<BackupFolder?> pickFolder() async {
    final picked = await _call<Map<Object?, Object?>>('pickFolder');
    if (picked == null) return null;
    return BackupFolder(
      uri: picked['uri']! as String,
      name: picked['name']! as String,
    );
  }

  @override
  Future<void> write(
    BackupFolder folder, {
    required String name,
    required List<int> bytes,
  }) async {
    await _call<void>('write', {
      'uri': folder.uri,
      'name': name,
      'bytes': Uint8List.fromList(bytes),
    });
  }

  @override
  Future<List<String>> listAutoBackups(BackupFolder folder) async {
    final names = await _call<List<Object?>>('listAutoBackups', {
      'uri': folder.uri,
    });
    return [for (final n in names ?? const <Object?>[]) n! as String];
  }

  @override
  Future<void> delete(BackupFolder folder, String name) async {
    await _call<void>('delete', {'uri': folder.uri, 'name': name});
  }
}

/// A folder on the local file system; its path is the [BackupFolder.uri].
class LocalFolderBackupDestination implements BackupDestination {
  const LocalFolderBackupDestination();

  Directory _dir(BackupFolder folder) {
    final dir = Directory(folder.uri);
    if (!dir.existsSync()) throw const BackupFolderNotFound();
    return dir;
  }

  @override
  Future<BackupFolder?> pickFolder() async {
    final uri = await FilePicker.pickDirectory();
    if (uri == null) return null;
    final path = uri.toFilePath();
    final parts = path.split(Platform.pathSeparator).where((s) => s.isNotEmpty);
    return BackupFolder(uri: path, name: parts.isEmpty ? path : parts.last);
  }

  @override
  Future<void> write(
    BackupFolder folder, {
    required String name,
    required List<int> bytes,
  }) async {
    final dir = _dir(folder);
    await File('${dir.path}${Platform.pathSeparator}$name').writeAsBytes(bytes);
  }

  @override
  Future<List<String>> listAutoBackups(BackupFolder folder) async => [
    for (final entity in _dir(folder).listSync())
      if (entity is File)
        if (_baseName(entity.path) case final name
            when name.startsWith('budget-auto-') && name.endsWith('.json'))
          name,
  ];

  static String _baseName(String path) =>
      path.split(Platform.pathSeparator).last;

  @override
  Future<void> delete(BackupFolder folder, String name) async {
    if (!isAutoBackupFileName(name)) throw ArgumentError.value(name, 'name');
    final file = File('${_dir(folder).path}${Platform.pathSeparator}$name');
    if (file.existsSync()) await file.delete();
  }
}
