import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../../domain/file_gateway.dart';

/// [FileGateway] on the system document picker (Storage Access Framework).
class SystemFileGateway implements FileGateway {
  const SystemFileGateway();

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
    final file = await FilePicker.pickFile(
      type: extensions.isEmpty ? FileType.any : FileType.custom,
      allowedExtensions: extensions.isEmpty ? null : extensions,
    );
    if (file == null) return null;
    return PickedFile(name: file.name, bytes: await file.readAsBytes());
  }
}
