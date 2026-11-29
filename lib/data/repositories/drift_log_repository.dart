import 'package:drift/drift.dart';

import '../../domain/log_entry.dart';
import '../../domain/log_repository.dart';
import '../db/database.dart';

class DriftLogRepository implements LogRepository {
  DriftLogRepository(this._db);

  final AppDatabase _db;

  @override
  Future<void> append(LogEntry entry, {required int keep}) async {
    await _db
        .into(_db.logEntries)
        .insert(
          LogEntriesCompanion.insert(
            timestamp: entry.timestamp,
            level: entry.level.name,
            category: entry.category.name,
            message: entry.message,
          ),
        );
    // Everything beyond the [keep] most recent entries goes.
    await _db.customUpdate(
      'DELETE FROM log_entries WHERE id NOT IN '
      '(SELECT id FROM log_entries ORDER BY id DESC LIMIT ?)',
      variables: [Variable.withInt(keep)],
      updates: {_db.logEntries},
    );
  }

  @override
  Future<List<LogEntry>> entries() async {
    final rows = await (_db.select(
      _db.logEntries,
    )..orderBy([(e) => OrderingTerm.desc(e.id)])).get();
    return [
      for (final r in rows)
        LogEntry(
          timestamp: r.timestamp,
          level: LogLevel.values.byName(r.level),
          category: LogCategory.values.byName(r.category),
          message: r.message,
        ),
    ];
  }

  @override
  Future<void> clear() => _db.delete(_db.logEntries).go();
}
