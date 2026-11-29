import 'log_entry.dart';

/// Storage of the application journal.
abstract interface class LogRepository {
  /// Appends [entry], then drops the oldest entries beyond [keep].
  Future<void> append(LogEntry entry, {required int keep});

  /// All entries, newest first.
  Future<List<LogEntry>> entries();

  Future<void> clear();
}
