/// Texts of the shared joint account.
library;

import 'package:intl/intl.dart';

import '../../application/sharing.dart';
import '../../domain/model/account.dart';
import '../../domain/model/joint_people.dart';
import '../../l10n/app_localizations.dart';

/// The name of the other person of [account], « L'autre » when it has none.
String otherPersonName(AppLocalizations l10n, Account? account) {
  if (account == null) return l10n.personOther;
  final joint = jointPeopleOf(account);
  final name = joint.people.where((p) => p.id != joint.me).firstOrNull?.name;
  return name == null || name.isEmpty ? l10n.personOther : name;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// « aujourd'hui 10:00 », « hier 20:14 » or « le 3 nov. à 10:00 ».
String lastSyncWhen(
  AppLocalizations l10n,
  String locale,
  DateTime? at,
  DateTime now,
) {
  if (at == null) return l10n.jointNever;
  final time = DateFormat.Hm(locale).format(at);
  if (_sameDay(at, now)) return l10n.jointWhenToday(time);
  if (_sameDay(at, DateTime(now.year, now.month, now.day - 1))) {
    return l10n.jointWhenYesterday(time);
  }
  return l10n.jointWhenOn(DateFormat.MMMd(locale).format(at), time);
}

/// « à 10:00 », « hier à 21:05 » or « le 3 nov. à 10:00 »; empty when unknown.
String changedWhen(
  AppLocalizations l10n,
  String locale,
  DateTime? at,
  DateTime now,
) {
  if (at == null) return '';
  final time = DateFormat.Hm(locale).format(at);
  if (_sameDay(at, now)) return l10n.jointAtToday(time);
  if (_sameDay(at, DateTime(now.year, now.month, now.day - 1))) {
    return l10n.jointAtYesterday(time);
  }
  return l10n.jointAtOn(DateFormat.MMMd(locale).format(at), time);
}

/// The line under the shared account on its card.
String sharedCardText(
  AppLocalizations l10n,
  String other,
  SharingState share,
) => share.updateRequired
    ? l10n.jointCardUpdate(other)
    : share.unreachable
    ? l10n.jointCardOffline(other)
    : share.disagreements.isNotEmpty
    ? l10n.jointCardToChoose(other, share.disagreements.length)
    : l10n.jointCardUpToDate(other);

/// The line under « Compte joint » in the Sync tab.
String sharedEntryText(
  AppLocalizations l10n,
  String locale,
  String other,
  SharingState share,
  DateTime now,
) {
  if (share.unreachable) return l10n.jointEntryNotFound(other);
  final at = share.lastSync;
  if (at == null) return l10n.jointEntry(other);
  return l10n.jointEntrySynced(
    other,
    _sameDay(at, now)
        ? DateFormat.Hm(locale).format(at)
        : DateFormat.MMMd(locale).format(at),
  );
}

/// The state pill of the shared account screen.
String sharedStatusText(AppLocalizations l10n, SharingState share) =>
    share.updateRequired
    ? l10n.jointStatusUpdate
    : share.unreachable
    ? l10n.jointStatusOffline
    : share.disagreements.isNotEmpty
    ? l10n.jointStatusToChoose(share.disagreements.length)
    : l10n.jointStatusUpToDate;
