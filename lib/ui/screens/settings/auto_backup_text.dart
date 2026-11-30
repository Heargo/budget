import 'package:intl/intl.dart';

import '../../../application/auto_backup.dart';
import '../../../domain/backup/auto_backup.dart';
import '../../../l10n/app_localizations.dart';

/// "Chaque jour", "Chaque semaine" or "Désactivée".
String autoBackupFrequencyLabel(
  AppLocalizations l10n,
  AutoBackupFrequency frequency,
) => switch (frequency) {
  AutoBackupFrequency.off => l10n.autoBackupOff,
  AutoBackupFrequency.daily => l10n.autoBackupDaily,
  AutoBackupFrequency.weekly => l10n.autoBackupWeekly,
};

/// "dernière aujourd'hui 08:12" or "dernière 22 nov. 08:12".
String autoBackupLastText(
  AppLocalizations l10n,
  DateTime at,
  DateTime now,
  String locale,
) {
  final time = DateFormat.Hm(locale).format(at);
  final sameDay =
      at.year == now.year && at.month == now.month && at.day == now.day;
  return sameDay
      ? l10n.autoBackupLastToday(time)
      : l10n.autoBackupLastOn(DateFormat.MMMd(locale).format(at), time);
}

/// The settings row subtitle: "Chaque jour · Documents/Budget · dernière …".
String autoBackupSubtitle(
  AppLocalizations l10n,
  AutoBackupSettings settings,
  DateTime now,
  String locale,
) {
  if (settings.frequency == AutoBackupFrequency.off) return l10n.autoBackupOff;
  final last = settings.lastSuccess;
  return [
    autoBackupFrequencyLabel(l10n, settings.frequency),
    ?settings.folder?.name,
    ?(last == null ? null : autoBackupLastText(l10n, last, now, locale)),
  ].join(' · ');
}

/// A short reason for a failure, from the error type name stored.
String autoBackupReasonText(AppLocalizations l10n, String? reason) =>
    switch (reason) {
      'BackupFolderNotFound' => l10n.autoBackupReasonFolderNotFound,
      _ => l10n.autoBackupReasonOther,
    };
