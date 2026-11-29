/// Severity of a journal entry.
enum LogLevel { info, warning, error }

/// Where a journal entry comes from.
enum LogCategory { app, sync, bank, http, ui }

/// One line of the application journal. The message never holds sensitive
/// data: see `maskSensitive`.
class LogEntry {
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
  });

  final DateTime timestamp;
  final LogLevel level;
  final LogCategory category;
  final String message;
}

/// Where the journal is written to.
abstract interface class AppLogger {
  Future<void> info(LogCategory category, String message);

  Future<void> warning(LogCategory category, String message);

  Future<void> error(LogCategory category, String message);
}
