import 'package:intl/intl.dart';

import 'log_entry.dart';

final _stamp = DateFormat('yyyy-MM-dd HH:mm:ss');
final _day = DateFormat('yyyy-MM-dd');

/// A journal line as shown and exported: time, level, category, message.
String formatLogLine(LogEntry e) =>
    '${_stamp.format(e.timestamp)} [${e.level.name.toUpperCase()}] '
    '${e.category.name} ${e.message}';

/// The text file of an export, one line per entry, in the order given.
String formatLogExport(List<LogEntry> entries) =>
    '${entries.map(formatLogLine).join('\n')}\n';

/// Name of the export file written on [today].
String logExportFileName(DateTime today) =>
    'budget-journal-${_day.format(today)}.txt';
