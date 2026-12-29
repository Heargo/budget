import '../../l10n/app_localizations.dart';

/// [label], or « Virement » for the default label of a transfer received from
/// the other phone, which travels empty.
String shownLabel(AppLocalizations l10n, String label) =>
    label.isEmpty ? l10n.transferLabel : label;
