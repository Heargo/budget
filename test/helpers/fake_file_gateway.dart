import 'package:budget/domain/file_gateway.dart';

/// One call to [FakeFileGateway.saveFile].
class SavedFile {
  const SavedFile({
    required this.suggestedName,
    required this.mimeType,
    required this.bytes,
  });

  final String suggestedName;
  final String mimeType;
  final List<int> bytes;
}

/// In-memory [FileGateway]: records saves, answers with configured results.
class FakeFileGateway implements FileGateway {
  FakeFileGateway({this.saveResult = true, this.pickResult, this.saveError});

  /// Thrown by [saveFile] when set (a platform failure).
  Object? saveError;

  /// What [saveFile] answers: false simulates a cancelled picker.
  bool saveResult;

  /// What [pickFile] answers: null simulates a cancelled picker.
  PickedFile? pickResult;

  final List<SavedFile> saved = [];

  /// The `extensions` of each [pickFile] call, in order.
  final List<List<String>> pickRequests = [];

  @override
  Future<bool> saveFile({
    required String suggestedName,
    required List<int> bytes,
    required String mimeType,
  }) async {
    final error = saveError;
    if (error != null) throw error;
    saved.add(
      SavedFile(suggestedName: suggestedName, mimeType: mimeType, bytes: bytes),
    );
    return saveResult;
  }

  @override
  Future<PickedFile?> pickFile({required List<String> extensions}) async {
    pickRequests.add(extensions);
    return pickResult;
  }
}
