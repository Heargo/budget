import 'dart:async';
import 'dart:typed_data';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:file_picker/file_picker.dart';

import '../../domain/file_gateway.dart';

/// [FileGateway] on the system document picker (Storage Access Framework).
class SystemFileGateway implements FileGateway {
  const SystemFileGateway();

  /// The erasure of [eraseLostCopies]: a pick waits for it, or its own copy
  /// could be erased before it is read.
  static Future<void> _lostErased = Future.value();

  /// To call at launch. Android may kill the app while the picker is open: the
  /// plugin then copies the chosen file at the next launch, and nothing reads
  /// it. Waits for that copy, then erases it.
  Future<void> eraseLostCopies() => _lostErased = _eraseLostCopies();

  Future<void> _eraseLostCopies() async {
    if (FilePickerPlatform.instance case final FilePickerAndroid android) {
      try {
        await android.retrieveLostData();
      } on Object {
        // Nothing to recover: only the erasure matters.
      }
    }
    await _eraseCopies();
  }

  @override
  Future<bool> saveFile({
    required String suggestedName,
    required List<int> bytes,
    required String mimeType,
  }) async {
    final uri = await FilePicker.saveFile(
      fileName: suggestedName,
      bytes: Uint8List.fromList(bytes),
      mimeType: mimeType,
    );
    return uri != null;
  }

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    await _lostErased;
    try {
      final file = await FilePicker.pickFile(
        type: extensions.isEmpty ? FileType.any : FileType.custom,
        allowedExtensions: extensions.isEmpty ? null : extensions,
      );
      if (file == null) return null;
      return PickedFile(name: file.name, bytes: await file.readAsBytes());
    } finally {
      await _eraseCopies();
    }
  }

  /// On Android the picker leaves a copy of every chosen file in the cache of
  /// the app: a private key would stay there in clear. Erases them all, those
  /// of earlier picks included.
  Future<void> _eraseCopies() async {
    try {
      await FilePicker.clearTemporaryFiles();
    } on Object {
      // The file was read: keep it. The next pick erases the copy.
    }
  }
}
