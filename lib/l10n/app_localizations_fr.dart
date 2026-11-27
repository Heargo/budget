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

  @override
  String get segmentExpense => 'Dépense';

  @override
  String get segmentIncome => 'Revenu';

  @override
  String get segmentTransfer => 'Virement';

  @override
  String get todayHint =>
      'Aujourd\'hui · saisie manuelle, rapprochée à la synchro';

  @override
  String get categoryOfExpense => 'Catégorie de dépense';

  @override
  String get categoryOfIncome => 'Catégorie de revenu';

  @override
  String get newCategoryButton => '+ Nouvelle';

  @override
  String get optionAccount => 'Compte';

  @override
  String get optionFrom => 'Depuis';

  @override
  String get optionTo => 'Vers';

  @override
  String get optionRepeat => 'Répétition';

  @override
  String get repeatOnce => 'Une seule fois';

  @override
  String get saveButton => 'Enregistrer';

  @override
  String get chooseAccountTitle => 'Choisir un compte';

  @override
  String get amountRequired => 'Saisissez un montant';

  @override
  String get transactionSaved => 'Opération enregistrée';

  @override
  String get transferLabel => 'Virement';

  @override
  String get deleteKeyTooltip => 'Effacer';

  @override
  String accountNumberMask(String number) {
    return '•• $number';
  }
}
