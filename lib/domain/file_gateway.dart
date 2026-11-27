/// A file chosen by the user.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final List<int> bytes;
}

/// The system file picker, behind a boundary so tests never open it.
abstract interface class FileGateway {
  /// Lets the user choose where to save [bytes]; false when cancelled.
  Future<bool> saveFile({
    required String suggestedName,
    required List<int> bytes,
    required String mimeType,
  });

  /// Lets the user choose a file with one of [extensions]; null when cancelled.
  Future<PickedFile?> pickFile({required List<String> extensions});
}
