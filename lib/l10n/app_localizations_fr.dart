// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Budget';

  @override
  String get monthSpendingTitle => 'Dépenses du mois';

  @override
  String get navHome => 'Accueil';

  @override
  String get navStats => 'Statistiques';

  @override
  String get navAdd => 'Ajouter une opération';

  @override
  String get navAccounts => 'Comptes';

  @override
  String get navSync => 'Synchro';

  @override
  String get statsTitle => 'Statistiques';

  @override
  String get accountsTitle => 'Mes comptes';

  @override
  String get syncTitle => 'Régularisation';

  @override
  String get newTransactionTitle => 'Nouvelle opération';

  @override
  String get closeTooltip => 'Fermer';
}
