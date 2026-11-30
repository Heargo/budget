/// How often the app backs itself up when it starts.
enum AutoBackupFrequency { off, daily, weekly }

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

String _two(int n) => n.toString().padLeft(2, '0');

/// Whether an automatic backup is due on [today]: never when [frequency] is
/// off, always when nothing was ever saved, else once per calendar day (daily)
/// or once the last success is 7 days old or more (weekly).
bool isAutoBackupDue({
  required AutoBackupFrequency frequency,
  required DateTime? lastSuccess,
  required DateTime today,
}) {
  if (frequency == AutoBackupFrequency.off) return false;
  if (lastSuccess == null) return true;
  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(
        DateTime.utc(lastSuccess.year, lastSuccess.month, lastSuccess.day),
      )
      .inDays;
  return switch (frequency) {
    AutoBackupFrequency.off => false,
    AutoBackupFrequency.daily => _day(lastSuccess).isBefore(_day(today)),
    AutoBackupFrequency.weekly => days >= 7,
  };
}

/// `budget-auto-AAAA-MM-JJ.json`, the automatic backup of [day].
String autoBackupFileName(DateTime day) =>
    'budget-auto-${day.year.toString().padLeft(4, '0')}-'
    '${_two(day.month)}-${_two(day.day)}.json';

final _autoPattern = RegExp(r'^budget-auto-\d{4}-\d{2}-\d{2}\.json$');

/// Whether [name] is `budget-auto-AAAA-MM-JJ.json`.
bool isAutoBackupFileName(String name) => _autoPattern.hasMatch(name);

/// The automatic backups among [names] to delete so that only the [keep]
/// newest stay, oldest first. Other files are never listed.
List<String> backupFilesToDelete(Iterable<String> names, {int keep = 10}) {
  final auto = names.where(_autoPattern.hasMatch).toList()..sort();
  final excess = auto.length - keep;
  return excess <= 0 ? const [] : auto.sublist(0, excess);
}
