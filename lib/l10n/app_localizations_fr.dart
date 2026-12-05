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
  String navTabSemantics(String name) {
    return '$name, onglet';
  }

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
  String get dateToday => 'Aujourd\'hui';

  @override
  String get dateYesterday => 'Hier';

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
  String get editTransactionTitle => 'Modifier l\'opération';

  @override
  String get deleteConfirmTitle => 'Supprimer cette opération ?';

  @override
  String get fixedByBankHint => 'Montant fixé par la banque';

  @override
  String get transferNeedsTwoAccounts =>
      'Un virement a besoin de deux comptes différents';

  @override
  String get transactionLocked => 'Cette opération ne peut pas être modifiée';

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
  String accountNumberMask(String number) {
    return '•• $number';
  }

  @override
  String get editCategoryTitle => 'Modifier la catégorie';

  @override
  String get archiveCategoryButton => 'Archiver';

  @override
  String get categoryTypeLocked =>
      'Le type d’une catégorie qui a des opérations ne peut pas être changé';

  @override
  String get newCategoryTitle => 'Nouvelle catégorie';

  @override
  String get nameLabel => 'Nom';

  @override
  String get iconSection => 'Icône';

  @override
  String get colorSection => 'Couleur';

  @override
  String get customColorTooltip => 'Couleur personnalisée';

  @override
  String get colorCodeLabel => 'Code couleur';

  @override
  String get okButton => 'OK';

  @override
  String get cancelButton => 'Annuler';

  @override
  String get monthlyBudgetLabel => 'Budget mensuel';

  @override
  String get perMonthSuffix => '€ / mois';

  @override
  String get createCategoryButton => 'Créer la catégorie';

  @override
  String get categoryNameRequired => 'Donnez un nom à la catégorie';

  @override
  String get categoryIcon_courses => 'Courses';

  @override
  String get categoryIcon_restaurant => 'Restaurant';

  @override
  String get categoryIcon_transport => 'Transport';

  @override
  String get categoryIcon_maison => 'Maison';

  @override
  String get categoryIcon_vacances => 'Vacances';

  @override
  String get categoryIcon_voyage => 'Voyage';

  @override
  String get categoryIcon_cadeau => 'Cadeau';

  @override
  String get categoryIcon_vetements => 'Vêtements';

  @override
  String get categoryIcon_energie => 'Énergie';

  @override
  String get categoryIcon_education => 'Éducation';

  @override
  String get categoryIcon_travail => 'Travail';

  @override
  String get categoryIcon_loisirs => 'Loisirs';

  @override
  String colorTooltip(int n) {
    return 'Couleur $n';
  }

  @override
  String get repeatWeekly => 'Chaque semaine';

  @override
  String get repeatBiweekly => 'Toutes les 2 semaines';

  @override
  String get repeatMonthly => 'Chaque mois';

  @override
  String get repeatQuarterly => 'Chaque trimestre';

  @override
  String get repeatSemiannual => 'Chaque semestre';

  @override
  String get repeatYearly => 'Chaque année';

  @override
  String get repeatDaily => 'Chaque jour';

  @override
  String get repeatCustomChoice => 'Tous les X jours…';

  @override
  String get repeatEveryLabel => 'Tous les';

  @override
  String repeatEveryN(int n, String unit) {
    return 'Tous les $n $unit';
  }

  @override
  String get unitDays => 'jours';

  @override
  String get unitWeeks => 'semaines';

  @override
  String get unitMonths => 'mois';

  @override
  String get repeatEndLabel => 'Fin';

  @override
  String get repeatEndNever => 'Jamais';

  @override
  String get repeatEndOnDate => 'À une date';

  @override
  String get repeatEndAfterCount => 'Après N fois';

  @override
  String get repeatMinusTooltip => 'Moins';

  @override
  String get repeatPlusTooltip => 'Plus';

  @override
  String get repeatMonthEarlierTooltip => 'Un mois plus tôt';

  @override
  String get repeatMonthLaterTooltip => 'Un mois plus tard';

  @override
  String get repeatFewerTooltip => 'Une de moins';

  @override
  String get repeatMoreTooltip => 'Une de plus';

  @override
  String repeatSummaryCount(String base, int n, String date) {
    return '$base · $n fois, dernière le $date';
  }

  @override
  String repeatSummaryUntil(String base, String date, int n) {
    return '$base · jusqu\'au $date ($n fois)';
  }

  @override
  String repeatNextDates(String dates) {
    return 'Prochaines : $dates';
  }

  @override
  String get validateButton => 'Valider';

  @override
  String get settingsTooltip => 'Réglages';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsPaletteTitle => 'Palette';

  @override
  String get settingsPaletteName_pastel => 'Pastel';

  @override
  String get settingsPaletteName_ocean => 'Océan';

  @override
  String get settingsPaletteName_sunset => 'Sunset';

  @override
  String get settingsPaletteName_sage => 'Sauge';

  @override
  String get settingsCategoriesTitle => 'Catégories';

  @override
  String get settingsAddCategory => '+ Ajouter';

  @override
  String get settingsSyncTitle => 'Synchronisation';

  @override
  String get settingsSyncOnLaunch => 'Synchro au lancement';

  @override
  String get settingsBiometricLock => 'Verrouillage biométrique';

  @override
  String get settingsBankAccess => 'Accès bancaire';

  @override
  String get settingsNotConfigured => 'Non configuré';

  @override
  String settingsExpensesGroup(int count) {
    return 'Dépenses · $count';
  }

  @override
  String settingsIncomeGroup(int count) {
    return 'Revenus · $count';
  }

  @override
  String get allAccountsPill => 'Tous les comptes';

  @override
  String spentInMonth(String month) {
    return 'Dépensé en $month';
  }

  @override
  String ofBudget(String amount) {
    return 'sur $amount de budget';
  }

  @override
  String get byCategoryTitle => 'Par catégorie';

  @override
  String get seeAll => 'Tout voir';

  @override
  String percentOfBudget(int percent) {
    return '$percent % du budget';
  }

  @override
  String get upcomingTitle => 'À venir ce mois';

  @override
  String get directDebit => 'Prélèvement';

  @override
  String get latestOperationsTitle => 'Dernières opérations';

  @override
  String get sourceManual => 'Manuel';

  @override
  String get backTooltip => 'Retour';

  @override
  String get transferButton => 'Virement';

  @override
  String accountsTotal(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Total sur $n comptes',
      one: 'Total sur $n compte',
    );
    return '$_temp0';
  }

  @override
  String get syncOkPill => 'Synchro OK';

  @override
  String get addAccountButton => 'Ajouter un compte';

  @override
  String get newAccountTitle => 'Nouveau compte';

  @override
  String get editAccountTitle => 'Modifier le compte';

  @override
  String get editAccountTooltip => 'Modifier';

  @override
  String get shortNameLabel => 'Nom court';

  @override
  String get accountDigitsLabel => '4 derniers chiffres';

  @override
  String get euroSuffix => '€';

  @override
  String get invalidAmount => 'Montant invalide';

  @override
  String get currentBalanceLabel => 'Solde actuel';

  @override
  String get accountKindCurrent => 'Courant';

  @override
  String get accountKindJoint => 'Joint';

  @override
  String get accountKindSavings => 'Épargne';

  @override
  String get accountNameRequired => 'Saisissez un nom';

  @override
  String scheduledTitle(String account) {
    return 'Programmés · $account';
  }

  @override
  String get scheduledAddButton => '+ Ajouter un paiement programmé';

  @override
  String get scheduledKindBill => 'Prélèvement';

  @override
  String get scheduledKindIncome => 'Revenu';

  @override
  String get scheduledKindTransfer => 'Virement programmé';

  @override
  String get scheduledKindSubscription => 'Abonnement';

  @override
  String scheduledTypeFrequency(String type, String frequency) {
    return '$type · $frequency';
  }

  @override
  String get scheduledDeleteTitle => 'Supprimer ce paiement programmé ?';

  @override
  String get scheduledDeleteMessage =>
      'Les opérations déjà créées sont conservées.';

  @override
  String get deleteButton => 'Supprimer';

  @override
  String get scheduledFreqDaily => 'chaque jour';

  @override
  String get scheduledFreqWeekly => 'chaque semaine';

  @override
  String get scheduledFreqBiweekly => 'toutes les 2 semaines';

  @override
  String get scheduledFreqMonthly => 'chaque mois';

  @override
  String get scheduledFreqQuarterly => 'chaque trimestre';

  @override
  String get scheduledFreqSemiannual => 'chaque semestre';

  @override
  String get scheduledFreqYearly => 'chaque année';

  @override
  String scheduledFreqEveryN(int n, String unit) {
    return 'tous les $n $unit';
  }

  @override
  String balanceTitle(String account) {
    return 'Solde prévu · $account';
  }

  @override
  String get homeForecastDetail => '30 jours · détail';

  @override
  String get balanceDays30 => '30 jours';

  @override
  String get balanceLegendBalance => 'Solde prévu';

  @override
  String get balanceLegendIncome => 'Rentrée';

  @override
  String get balanceLegendDebit => 'Prélèvement';

  @override
  String get balanceLegendLow => 'Point bas';

  @override
  String get balanceAxisToday => 'auj.';

  @override
  String get balanceIn30 => 'Dans 30 jours';

  @override
  String balanceLow(String date) {
    return 'Point bas · $date';
  }

  @override
  String balanceIncludeVariable(String amount) {
    return 'Inclure les dépenses variables estimées ($amount/jour)';
  }

  @override
  String habitSeen(String years) {
    return 'Habitude annuelle · vue en $years';
  }

  @override
  String habitYearsAnd(String head, String last) {
    return '$head et $last';
  }

  @override
  String get statsTabEvolution => 'Évolution';

  @override
  String get statsCumulativeTitle => 'Cumul des dépenses';

  @override
  String get statsLegendThisMonth => 'Ce mois';

  @override
  String get statsLegendProjection => 'Projection';

  @override
  String get statsLegendAverage => 'Moy. 3 mois';

  @override
  String get statsLegendBudget => 'Budget';

  @override
  String statsForecastPlanned(String amount) {
    return '→ $amount prévu';
  }

  @override
  String get statsVsAverage => 'vs moyenne 3 mois';

  @override
  String statsVsMonth(String month) {
    return 'vs $month';
  }

  @override
  String get statsDailySubtitle => '7 derniers jours';

  @override
  String statsVsPreviousMonth(String percent, String month) {
    return '$percent vs $month';
  }

  @override
  String get statsSeasonHabitsNote =>
      'Repérées automatiquement quand une dépense similaire revient à la même période deux années de suite. Activées, elles s\'ajoutent à la prévision du mois et au solde prévu des comptes. Supprimée, une habitude disparaît des listes et ne revient pas ; ses dépenses comptent alors comme dépenses variables.';

  @override
  String get statsSeasonNoHabits => 'Aucune habitude détectée pour l\'instant';

  @override
  String statsNextMonthForecast(String month) {
    return '$month prévu';
  }

  @override
  String get statsDailyTitle => 'Dépenses par jour';

  @override
  String statsDayBarLabel(String day, String amount) {
    return '$day : $amount';
  }

  @override
  String get statsTabCategories => 'Catégories';

  @override
  String get statsCategoriesTitle => 'Répartition des dépenses';

  @override
  String get statsCategoriesSpent => 'dépensé';

  @override
  String get statsNoBudget => 'Pas de budget';

  @override
  String statsBudgetLeft(String budget, String left) {
    return 'Budget $budget · reste $left';
  }

  @override
  String get statsTabSeason => 'Saison';

  @override
  String statsSeasonTitle(String years) {
    return 'Saisonnalité · $years';
  }

  @override
  String get statsSeasonHabitsTitle => 'Habitudes annuelles détectées';

  @override
  String statsSeasonEstimate(String amount) {
    return '~$amount';
  }

  @override
  String statsSeasonWindow(String start, String end, String month) {
    return '$start–$end $month';
  }

  @override
  String statsSeasonYear(String year, String amount) {
    return '$year : $amount';
  }

  @override
  String statsSeasonHabitToggle(String habit) {
    return 'Compter $habit dans la prévision';
  }

  @override
  String statsSeasonMoreHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres habitudes',
      one: '$count autre habitude',
    );
    return '$_temp0';
  }

  @override
  String get statsTabTrend => 'Tendance';

  @override
  String get statsTabSavings => 'Épargne';

  @override
  String get statsFilterAccountsTitle => 'Comptes affichés';

  @override
  String get statsFilterSavingsTitle => 'Épargne calculée sur';

  @override
  String get statsFilterAllSub => 'Tous les comptes réunis';

  @override
  String get statsFilterSavingsAllSub =>
      'Revenus − dépenses, quel que soit le compte';

  @override
  String get statsFilterSavingsSavingsSub =>
      'Seulement ce qui a été versé sur vos comptes d\'épargne';

  @override
  String statsFilterBalance(String amount) {
    return 'Solde $amount';
  }

  @override
  String statsFilterSemantics(String title, String choice) {
    return '$title : $choice. Changer';
  }

  @override
  String get statsSavingsModeSavings => 'Comptes d\'épargne';

  @override
  String get statsSavingsUnitMonth => 'Par mois';

  @override
  String get statsSavingsUnitYear => 'Par année';

  @override
  String get statsSavingsTitleAll => 'Économies : revenus − dépenses';

  @override
  String get statsSavingsTitleSavings => 'Versé sur l\'épargne';

  @override
  String get statsSavingsSubAll =>
      'Tous les comptes · virements entre vos comptes exclus';

  @override
  String statsSavingsSubSavings(String accounts) {
    return 'Solde de $accounts : versements − retraits + intérêts';
  }

  @override
  String statsSavingsDetailMonthNow(String period) {
    return '$period · en cours';
  }

  @override
  String statsSavingsDetailYearNow(String period, String month) {
    return '$period · jusqu\'à fin $month';
  }

  @override
  String get statsSavingsIncome => 'Revenus';

  @override
  String get statsSavingsExpenses => 'Dépenses';

  @override
  String get statsSavingsSaved => 'Économies';

  @override
  String get statsSavingsDeposits => 'Versements';

  @override
  String get statsSavingsWithdrawals => 'Retraits';

  @override
  String get statsSavingsInterest => 'Intérêts';

  @override
  String get statsSavingsVariation => 'Variation';

  @override
  String get statsSavingsTotalMonths => 'Total 12 mois';

  @override
  String statsSavingsTotalSince(String year) {
    return 'Total depuis $year';
  }

  @override
  String get statsSavingsAverageMonth => 'Moyenne par mois';

  @override
  String get statsSavingsAverageYear => 'Moyenne par an';

  @override
  String get statsSavingsRateAll => 'Taux d\'épargne';

  @override
  String get statsSavingsRateSavings => 'Part des revenus';

  @override
  String get statsSavingsLegendSetAside => 'Mis de côté';

  @override
  String get statsSavingsLegendOverspent => 'Dépensé plus que gagné';

  @override
  String get statsSavingsLegendWithdrawn => 'Retiré';

  @override
  String get statsSavingsLegendCurrent => 'En cours';

  @override
  String get statsSavingsExplainTitle => 'Comment c\'est calculé ?';

  @override
  String get statsSavingsExplainAll =>
      'Tous les comptes : tout ce qui reste à la fin de la période, quel que soit le compte. Une économie négative est un mois où vous avez dépensé plus que vos revenus.';

  @override
  String get statsSavingsExplainSavings =>
      'Comptes d\'épargne : ce qui a vraiment été mis de côté. Choisissez le type Épargne d\'un compte depuis Comptes › Modifier.';

  @override
  String get statsSavingsEmptyTitle => 'Aucun compte d\'épargne';

  @override
  String get statsSavingsEmptyBody =>
      'Choisissez le type Épargne pour votre livret ou votre compte épargne, pour voir ce que vous mettez de côté chaque mois.';

  @override
  String get statsSavingsOpenAccounts => 'Ouvrir Comptes';

  @override
  String statsSavingsBar(String period, String value) {
    return '$period : $value';
  }

  @override
  String get statsTrendTitle => '6 derniers mois';

  @override
  String get statsSeasonForecastMonths => 'Mois prévus';

  @override
  String get statsSeasonOtherMonths => 'Autres mois';

  @override
  String statsSeasonAverageMonth(String value) {
    return 'Mois moyen (×$value)';
  }

  @override
  String get statsSeasonExplain =>
      'Coefficient = dépenses du mois par rapport à un mois moyen. Chiffres affichés pour les mois prévus et les écarts marqués.';

  @override
  String get statsSeasonNoHistory =>
      'Pas encore assez d\'historique pour calculer la saisonnalité.';

  @override
  String statsTrendRange(String start, String end) {
    return '$start → $end';
  }

  @override
  String get statsTrendActual => 'Réel';

  @override
  String statsTrendForecastUntil(String month) {
    return 'Prévu d\'ici fin $month';
  }

  @override
  String get statsTrendNoValue => '—';

  @override
  String get statsTrendNoHistory =>
      'Pas encore assez d\'historique pour afficher la tendance.';

  @override
  String get statsTrendBudget => 'Budget';

  @override
  String get statsEvolutionHelp =>
      'Touchez le graphique pour lire un jour, une ligne de la légende pour isoler sa courbe.';

  @override
  String statsEvolutionTipToday(String date) {
    return '$date · aujourd\'hui';
  }

  @override
  String statsEvolutionTipForecast(String date) {
    return '$date · prévu';
  }

  @override
  String statsEvolutionSummary(
    String month,
    String spent,
    int day,
    String forecast,
  ) {
    return 'Cumul des dépenses de $month : $spent au $day, $forecast prévus';
  }

  @override
  String statsEvolutionSummaryAverage(String amount) {
    return 'moyenne 3 mois $amount';
  }

  @override
  String statsCategoriesTooltip(String category, String amount, String share) {
    return '$category · $amount · $share %';
  }

  @override
  String get statsTrendForecastTitle => 'Comment est calculée la prévision ?';

  @override
  String get statsTrendForecastBody =>
      'Dépenses déjà passées + moyenne journalière des dépenses variables (3 derniers mois) × jours restants × coefficient saisonnier du mois (mêmes mois des années précédentes) + habitudes annuelles détectées + prélèvements et virements programmés.';

  @override
  String syncPillOpen(int count) {
    return '$count à vérifier';
  }

  @override
  String get syncPillDone => 'Tout est à jour';

  @override
  String syncHeaderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comptes',
      one: '$count compte',
    );
    return 'Open banking · $_temp0';
  }

  @override
  String syncAutoLine(String date) {
    return 'Auto chaque jour à 06:00 et au lancement si > 24 h · accès valide jusqu\'au $date';
  }

  @override
  String syncLastSyncToday(String time) {
    return 'Dernière synchro aujourd\'hui $time';
  }

  @override
  String syncLastSyncOn(String date, String time) {
    return 'Dernière synchro $date $time';
  }

  @override
  String get syncNever => 'Jamais synchronisé';

  @override
  String get syncCounterAuto => 'Rapprochées auto';

  @override
  String get syncCounterReview => 'À vérifier';

  @override
  String get syncCounterRules => 'Règles';

  @override
  String get syncNow => 'Synchroniser maintenant';

  @override
  String get syncRunning => 'Synchronisation…';

  @override
  String get syncKindNew => 'Nouvelle transaction';

  @override
  String get syncKindMismatch => 'Écart de montant';

  @override
  String get syncKindLabel => 'Libellé à lier';

  @override
  String get syncKindTransfer => 'Virement interne';

  @override
  String get syncKindMissing => 'Saisie non trouvée';

  @override
  String get syncBank => 'BANQUE';

  @override
  String get syncEntry => 'SAISIE';

  @override
  String get syncExplainNew =>
      'Cette opération bancaire n\'est pas dans ton budget.';

  @override
  String get syncExplainMismatch =>
      'Même opération, mais le montant saisi diffère de celui de la banque.';

  @override
  String get syncExplainLabel =>
      'Le libellé bancaire ressemble peu à ta saisie : c\'est peut-être la même opération.';

  @override
  String get syncExplainTransfer =>
      'Deux mouvements opposés le même jour entre tes comptes.';

  @override
  String get syncExplainMissing => 'Cette saisie n\'apparaît pas à la banque.';

  @override
  String get syncActionAdd => 'Ajouter';

  @override
  String get syncActionIgnore => 'Ignorer';

  @override
  String syncActionCorrect(String amount) {
    return 'Corriger à $amount';
  }

  @override
  String get syncActionKeep => 'Garder ma saisie';

  @override
  String get syncActionLink => 'Lier';

  @override
  String get syncActionLinkRule => 'Lier + créer une règle';

  @override
  String get syncActionLinkTransfer => 'Lier en virement';

  @override
  String get syncActionSeparate => 'Garder séparés';

  @override
  String get syncActionCash => 'Payé en espèces';

  @override
  String get syncActionDelete => 'Supprimer la saisie';

  @override
  String get syncDoneAdd => 'Ajoutée à ton budget';

  @override
  String get syncDoneIgnore => 'Ignorée';

  @override
  String syncDoneCorrect(String amount) {
    return 'Montant corrigé à $amount et lié';
  }

  @override
  String get syncDoneKeep => 'Saisie conservée et liée';

  @override
  String get syncDoneLink => 'Lié';

  @override
  String get syncDoneLinkRule =>
      'Lié · règle créée pour les prochaines synchros';

  @override
  String get syncDoneTransfer => 'Virement interne créé';

  @override
  String get syncDoneSeparate => 'Gardés séparés';

  @override
  String get syncDoneCash => 'Marquée payée en espèces';

  @override
  String get syncDoneDelete => 'Saisie supprimée';

  @override
  String get syncRulesTitle => 'Règles apprises';

  @override
  String get syncRulesEmpty => 'Aucune règle pour l\'instant';

  @override
  String get settingsDataTitle => 'Données';

  @override
  String get settingsExportBackup => 'Exporter une sauvegarde';

  @override
  String get settingsRestoreBackup => 'Restaurer une sauvegarde';

  @override
  String get settingsImportSpreadsheet => 'Importer depuis une autre app';

  @override
  String get backupExportTitle => 'Exporter une sauvegarde';

  @override
  String get backupCountAccounts => 'Comptes';

  @override
  String get backupCountCategories => 'Catégories';

  @override
  String get backupCountTransactions => 'Opérations';

  @override
  String get backupCountScheduled => 'Paiements programmés';

  @override
  String get backupCountRules => 'Règles apprises';

  @override
  String get backupNoSecrets => 'Sans les secrets bancaires';

  @override
  String get backupSave => 'Enregistrer le fichier';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupRestoreTitle => 'Restaurer une sauvegarde';

  @override
  String backupRestoreExportedAt(String date) {
    return 'Exportée le $date';
  }

  @override
  String backupRestoreWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations',
      one: '$count opération',
    );
    return 'Remplace les données actuelles ($_temp0)';
  }

  @override
  String get backupRestoreAction => 'Restaurer';

  @override
  String get backupRestored => 'Sauvegarde restaurée';

  @override
  String get backupRestoreUnreadable => 'Ce fichier n\'a pas pu être lu';

  @override
  String get backupErrorNotABackup => 'Ce fichier n\'est pas une sauvegarde';

  @override
  String get backupErrorUnreadable => 'Version de sauvegarde illisible';

  @override
  String get backupErrorNewer =>
      'Sauvegarde d\'une version plus récente de l\'app';

  @override
  String backupErrorInvalid(String field, String section) {
    return 'Sauvegarde invalide : « $field » incorrect dans $section';
  }

  @override
  String backupErrorDup(String id, String section) {
    return 'Sauvegarde invalide : identifiant « $id » en double dans $section';
  }

  @override
  String backupErrorMissingAccount(String id) {
    return 'Sauvegarde invalide : le compte « $id » est introuvable';
  }

  @override
  String backupErrorMissingCategory(String id) {
    return 'Sauvegarde invalide : la catégorie « $id » est introuvable';
  }

  @override
  String backupErrorTransfer(String id) {
    return 'Sauvegarde invalide : le virement « $id » est incomplet';
  }

  @override
  String backupErrorDate(String value) {
    return 'Sauvegarde invalide : date « $value » incorrecte';
  }

  @override
  String get sourceImported => 'Importé';

  @override
  String get sourceAdjustment => 'Ajustement';

  @override
  String get importTitle => 'Importer depuis une autre app';

  @override
  String importSummary(int expenses, int incomes, int transfers) {
    String _temp0 = intl.Intl.pluralLogic(
      expenses,
      locale: localeName,
      other: '$expenses dépenses',
      one: '1 dépense',
    );
    String _temp1 = intl.Intl.pluralLogic(
      incomes,
      locale: localeName,
      other: '$incomes revenus',
      one: '1 revenu',
    );
    String _temp2 = intl.Intl.pluralLogic(
      transfers,
      locale: localeName,
      other: '$transfers virements',
      one: '1 virement',
    );
    return '$_temp0 · $_temp1 · $_temp2';
  }

  @override
  String importPeriod(String from, String to) {
    return 'Du $from au $to';
  }

  @override
  String get importAccountsTitle => 'Comptes';

  @override
  String get importCategoriesTitle => 'Catégories';

  @override
  String get importNewAccount => 'Nouveau compte';

  @override
  String get importNewCategory => 'Nouvelle catégorie';

  @override
  String importSkipEntered(int count) {
    return 'Ignorer les opérations déjà saisies ($count)';
  }

  @override
  String importRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes rejetées',
      one: '1 ligne rejetée',
    );
    return '$_temp0';
  }

  @override
  String get importReasonDate => 'date invalide';

  @override
  String get importReasonAmount => 'montant invalide';

  @override
  String get importReasonPositive => 'le montant doit être positif';

  @override
  String importReasonMissing(String field) {
    return '$field manquant';
  }

  @override
  String importReasonCurrency(String currency) {
    return 'devise non prise en charge ($currency)';
  }

  @override
  String importAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importer $count opérations',
      one: 'Importer 1 opération',
      zero: '0 opération à importer',
    );
    return '$_temp0';
  }

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations importées',
      one: '1 opération importée',
    );
    return '$_temp0';
  }

  @override
  String get importUnreadable => 'Fichier non reconnu';

  @override
  String importScheduled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paiements réguliers',
      one: '1 paiement régulier',
    );
    return '$_temp0';
  }

  @override
  String importUncategorized(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations sans catégorie',
      one: '1 opération sans catégorie',
    );
    return '$_temp0';
  }

  @override
  String importAlreadyImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count déjà importées',
      one: '1 déjà importée',
    );
    return '$_temp0';
  }

  @override
  String importBalanceGap(String legacy, String after) {
    return 'Ancienne app : $legacy · ici après l\'import : $after';
  }

  @override
  String get importAdjustOpening => 'Ajuster le solde d\'ouverture';

  @override
  String get importIncludeDisabled => 'Importer les paiements désactivés';

  @override
  String get categoryGroup_quotidien => 'Quotidien';

  @override
  String get categoryIcon_cafe => 'Café';

  @override
  String get categoryIcon_bar => 'Bar';

  @override
  String get categoryIcon_boulangerie => 'Boulangerie';

  @override
  String get categoryIcon_tabac => 'Tabac';

  @override
  String get categoryGroup_maison => 'Maison';

  @override
  String get categoryIcon_loyer => 'Loyer';

  @override
  String get categoryIcon_eau => 'Eau';

  @override
  String get categoryIcon_internet => 'Internet';

  @override
  String get categoryIcon_telephone => 'Téléphone';

  @override
  String get categoryIcon_meubles => 'Meubles';

  @override
  String get categoryIcon_bricolage => 'Bricolage';

  @override
  String get categoryIcon_jardin => 'Jardin';

  @override
  String get categoryIcon_menage => 'Ménage';

  @override
  String get categoryGroup_transport => 'Transport';

  @override
  String get categoryIcon_voiture => 'Voiture';

  @override
  String get categoryIcon_carburant => 'Carburant';

  @override
  String get categoryIcon_parking => 'Parking';

  @override
  String get categoryIcon_train => 'Train';

  @override
  String get categoryIcon_bus => 'Bus';

  @override
  String get categoryIcon_velo => 'Vélo';

  @override
  String get categoryIcon_avion => 'Avion';

  @override
  String get categoryIcon_taxi => 'Taxi';

  @override
  String get categoryGroup_sante => 'Santé et soin';

  @override
  String get categoryIcon_sante => 'Santé';

  @override
  String get categoryIcon_pharmacie => 'Pharmacie';

  @override
  String get categoryIcon_sport => 'Sport';

  @override
  String get categoryIcon_beaute => 'Beauté';

  @override
  String get categoryIcon_coiffeur => 'Coiffeur';

  @override
  String get categoryGroup_loisirs => 'Loisirs';

  @override
  String get categoryIcon_cinema => 'Cinéma';

  @override
  String get categoryIcon_musique => 'Musique';

  @override
  String get categoryIcon_jeux => 'Jeux';

  @override
  String get categoryIcon_livres => 'Livres';

  @override
  String get categoryIcon_sorties => 'Sorties';

  @override
  String get categoryGroup_famille => 'Famille et proches';

  @override
  String get categoryIcon_famille => 'Famille';

  @override
  String get categoryIcon_enfants => 'Enfants';

  @override
  String get categoryIcon_bebe => 'Bébé';

  @override
  String get categoryIcon_animaux => 'Animaux';

  @override
  String get categoryIcon_amis => 'Amis';

  @override
  String get categoryIcon_anniversaire => 'Anniversaire';

  @override
  String get categoryGroup_argent => 'Argent';

  @override
  String get categoryIcon_salaire => 'Salaire';

  @override
  String get categoryIcon_banque => 'Banque';

  @override
  String get categoryIcon_epargne => 'Épargne';

  @override
  String get categoryIcon_investissement => 'Investissement';

  @override
  String get categoryIcon_impots => 'Impôts';

  @override
  String get categoryIcon_assurance => 'Assurance';

  @override
  String get categoryIcon_remboursement => 'Remboursement';

  @override
  String get categoryIcon_dons => 'Dons';

  @override
  String get categoryIcon_abonnements => 'Abonnements';

  @override
  String get categoryIcon_frais => 'Frais';

  @override
  String get categoryGroup_divers => 'Divers';

  @override
  String get categoryIcon_electronique => 'Électronique';

  @override
  String get categoryIcon_autre => 'Autre';

  @override
  String get operationsTitle => 'Opérations';

  @override
  String get operationsEmpty => 'Aucune opération';

  @override
  String get operationsSearchHint => 'Rechercher une opération';

  @override
  String get operationsTypeAll => 'Tout';

  @override
  String get operationsTypeExpenses => 'Dépenses';

  @override
  String get operationsTypeIncome => 'Revenus';

  @override
  String get operationsTypeTransfers => 'Virements';

  @override
  String get operationsTotalLabel => 'Dépenses affichées';

  @override
  String get deleteBankWarning =>
      'Cette opération figure sur votre relevé bancaire. Elle ne sera pas recréée par la synchro et le solde du compte sera décalé.';

  @override
  String get bankLinkedTitle => 'Liée à la banque';

  @override
  String get bankStatusPending => 'En attente de la banque';

  @override
  String get bankStatusAbsent => 'Introuvable à la banque';

  @override
  String get operationsLegend =>
      'Touchez une opération pour la modifier, balayez-la vers la gauche pour la supprimer. À droite : chaîne = liée à la banque, horloge = en attente de la banque (5 jours ou moins), chaîne brisée rouge = introuvable à la banque.';

  @override
  String get bankCardSubtitleBank => 'Créée depuis le relevé bancaire';

  @override
  String get bankCardSubtitleMatched =>
      'Votre saisie est liée à cette transaction';

  @override
  String get bankCardBlock => 'Banque';

  @override
  String bankCardBooked(String date) {
    return 'Passée à la banque $date';
  }

  @override
  String bankCardDelay(String days) {
    return '($days j)';
  }

  @override
  String bankCardRef(String reference) {
    return 'Réf. $reference';
  }

  @override
  String get bankCardNote =>
      'Le montant vient du relevé : la banque fait foi. La date reste la vôtre, la banque passe souvent les opérations avec retard.';

  @override
  String get editAnywayButton => 'Modifier quand même';

  @override
  String get editAnywayTitle => 'Modifier une opération validée ?';

  @override
  String get editAnywayBody =>
      'Cette opération figure sur votre relevé bancaire. Si vous changez le montant, le solde du compte sera décalé par rapport à la banque.';

  @override
  String get operationsSeeAll => 'Voir tout';

  @override
  String get scheduledSeeAll => 'Tout voir';

  @override
  String get scheduledGroupActive => 'Actifs';

  @override
  String get scheduledGroupPaused => 'En pause';

  @override
  String get scheduledGroupEnded => 'Terminés';

  @override
  String get scheduledAllAccounts => 'Tous';

  @override
  String get editScheduledTitle => 'Modifier le paiement programmé';

  @override
  String get scheduledSwitchTooltip => 'Mettre en pause';

  @override
  String get scheduledListTitle => 'Paiements programmés';

  @override
  String get scheduledFreqOnce => 'une fois';

  @override
  String get scheduleButton => 'Programmer';

  @override
  String get dateTomorrow => 'Demain';

  @override
  String scheduledSaved(String date) {
    return 'Programmé pour le $date';
  }

  @override
  String operationsUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations à venir',
      one: '1 opération à venir',
    );
    return '$_temp0';
  }

  @override
  String get habitDelete => 'Supprimer l\'habitude';

  @override
  String get habitDeleteTitle => 'Supprimer cette habitude ?';

  @override
  String get habitDeleted => 'Habitude supprimée';

  @override
  String habitDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count habitudes supprimées',
      one: '$count habitude supprimée',
    );
    return '$_temp0';
  }

  @override
  String get habitRestore => 'Restaurer';

  @override
  String get habitDeletedSheetTitle => 'Habitudes supprimées';

  @override
  String get habitUndo => 'Annuler';

  @override
  String get settingsAccountsTitle => 'Comptes et budget';

  @override
  String get settingsDefaultAccount => 'Compte par défaut';

  @override
  String get settingsHomeFilter => 'Accueil ouvert sur';

  @override
  String get settingsHomeFilterAll => 'Tous les comptes';

  @override
  String get settingsHomeFilterDefault => 'Compte par défaut';

  @override
  String get budgetTitle => 'Budget mensuel';

  @override
  String get budgetOpenTooltip => 'Ouvrir la répartition du budget';

  @override
  String get settingsBudget => 'Budget mensuel';

  @override
  String settingsBudgetSummary(String total, String status) {
    return '$total / mois · $status';
  }

  @override
  String get accountsBudgetButton => 'Budget';

  @override
  String get budgetAccountsTotalLabel => 'Budget des comptes';

  @override
  String budgetUnallocated(String amount) {
    return '$amount non répartis';
  }

  @override
  String get budgetBalanced => 'Réparti';

  @override
  String budgetOver(String amount) {
    return 'Dépassement de $amount';
  }

  @override
  String budgetCategoriesLine(String amount) {
    return 'Catégories $amount';
  }

  @override
  String budgetRestLine(String amount) {
    return 'Non réparti $amount';
  }

  @override
  String budgetBeyondLine(String amount) {
    return 'Au-delà $amount';
  }

  @override
  String budgetSpentThisMonth(String amount) {
    return 'dépensé ce mois $amount';
  }

  @override
  String get budgetNoBudget => 'Sans budget';

  @override
  String budgetNoBudgetSpent(String amount) {
    return 'Sans budget · dépensé $amount';
  }

  @override
  String budgetShareSpent(int share, String spent) {
    return '$share % du total · dépensé $spent';
  }

  @override
  String get budgetNote =>
      'Les catégories sont communes à tous les comptes : leur total se compare à la somme des budgets des comptes. Un dépassement est signalé, pas bloqué.';

  @override
  String budgetDecTooltip(String amount) {
    return 'Moins $amount';
  }

  @override
  String budgetIncTooltip(String amount) {
    return 'Plus $amount';
  }

  @override
  String get budgetAccountsSection => 'Comptes';

  @override
  String get budgetCategoriesSection => 'Catégories de dépense';

  @override
  String budgetWithoutBudget(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catégories sans budget',
      one: '$count catégorie sans budget',
    );
    return '$_temp0';
  }

  @override
  String get daySpendingTitle => 'Dépenses du jour';

  @override
  String get weekSpendingTitle => 'Dépenses de la semaine';

  @override
  String get yearSpendingTitle => 'Dépenses de l\'année';

  @override
  String get remainingOnAccounts => 'Reste sur les comptes';

  @override
  String remainingOnAccount(String name) {
    return 'Reste sur le $name';
  }

  @override
  String get spentInDay => 'Dépensé ce jour';

  @override
  String get spentInWeek => 'Dépensé sur la semaine';

  @override
  String get spentInYear => 'Dépensé sur l\'année';

  @override
  String get periodUnitDay => 'Jour';

  @override
  String get periodUnitWeek => 'Semaine';

  @override
  String get periodUnitMonth => 'Mois';

  @override
  String get periodUnitYear => 'Année';

  @override
  String get periodBackToToday => 'Revenir à aujourd\'hui';

  @override
  String get periodSheetTitle => 'Période affichée';

  @override
  String get periodCurrentSub => 'Mois en cours · prévision';

  @override
  String get periodPastSub => 'Réel';

  @override
  String get periodNote =>
      'Budget de la période au prorata du budget mensuel. La prévision n\'existe que pour le mois en cours.';

  @override
  String get settingsBankConfigured => 'Accès configuré';

  @override
  String get settingsBankKeyInvalidated => 'Clé à régénérer';

  @override
  String get settingsBankConfigure => 'Configurer';

  @override
  String get settingsBankRegenerate => 'Régénérer la clé';

  @override
  String get bankConfigureTitle => 'Configurer l\'accès bancaire';

  @override
  String get bankStepGenerate => '1. Générer ou importer la clé';

  @override
  String get bankGenerateButton => 'Générer et sauvegarder';

  @override
  String get bankKeyGenerated => 'Clé générée';

  @override
  String get bankImportButton => 'Importer une clé';

  @override
  String get bankKeyHelp =>
      'La clé est créée dans l\'app, sauvegardée dans un fichier chiffré par une phrase de passe, puis placée dans le Keystore du téléphone. Vous pouvez aussi importer une sauvegarde ou une clé PEM.';

  @override
  String get bankPassphraseLabel => 'Phrase de passe';

  @override
  String get bankPassphraseConfirmLabel => 'Confirmer la phrase de passe';

  @override
  String get bankPassphraseSubmit => 'Valider';

  @override
  String get bankPassphraseError =>
      '12 caractères minimum, identiques dans les deux champs.';

  @override
  String get bankPassphraseCreateHelp =>
      'Elle chiffre le fichier de sauvegarde. Quiconque a le fichier et la phrase de passe peut signer : gardez-les séparés.';

  @override
  String get bankPassphraseOpenHelp =>
      'Saisissez la phrase de passe de cette sauvegarde.';

  @override
  String get bankGenerateError =>
      'La clé n\'a pas pu être créée ou enregistrée. Rien n\'a été importé.';

  @override
  String get bankImportError =>
      'Import impossible : phrase de passe fausse ou fichier qui n\'est pas une clé RSA.';

  @override
  String get bankStepShare => '2. Partager le certificat';

  @override
  String get bankShareHelp =>
      'Dans le control panel d\'Enable Banking : créez une application, choisissez « Import your own public key », importez le certificat partagé, puis copiez l\'id de l\'application.';

  @override
  String get bankShareButton => 'Partager le certificat';

  @override
  String get bankStepAppId => '3. Saisir l\'id d\'application';

  @override
  String get bankAppIdLabel => 'Id d\'application';

  @override
  String get bankAppIdInvalid => 'Id invalide : un UUID est attendu.';

  @override
  String get bankSaveButton => 'Enregistrer';

  @override
  String get bankRegenerateTitle => 'Régénérer la clé ?';

  @override
  String get bankRegenerateBody =>
      'L\'ancien enregistrement Enable Banking deviendra inutilisable : il faudra partager le nouveau certificat et saisir un nouvel id d\'application.';

  @override
  String get bankRegenerateConfirm => 'Régénérer';

  @override
  String get settingsBankAdd => 'Ajouter une banque';

  @override
  String get settingsBankRenew => 'Renouveler l\'accès';

  @override
  String settingsBankActive(String date) {
    return 'Accès actif · renouveler avant le $date';
  }

  @override
  String get bankAddTitle => 'Ajouter une banque';

  @override
  String get bankSearchLabel => 'Rechercher une banque';

  @override
  String get bankConnectError =>
      'La connexion à la banque a échoué. Réessayez.';

  @override
  String get bankConnectErrorState =>
      'Le retour de la banque ne correspond pas à la demande : connexion refusée.';

  @override
  String get bankLinkTitle => 'Associer les comptes';

  @override
  String get bankLinkHelp =>
      'Choisissez le compte de l\'app qui correspond à chaque compte bancaire.';

  @override
  String get bankLinkUnlinked => 'Non associé';

  @override
  String get bankLinkNewAccount => 'Nouveau compte';

  @override
  String get bankLinkSave => 'Enregistrer';

  @override
  String get bankNewAccountName => 'Nom du compte';

  @override
  String get bankNewAccountSave => 'Créer le compte';

  @override
  String homeBankExpiry(String date) {
    return 'Accès bancaire : renouvelez-le avant le $date';
  }

  @override
  String get reorderButton => 'Réorganiser';

  @override
  String get reorderDone => 'Terminé';

  @override
  String get reorderHandleTooltip => 'Déplacer';

  @override
  String get syncKindGap => 'Écart de solde';

  @override
  String get syncExplainGap =>
      'Le solde de la banque diffère de celui de l\'app. Vérifie tes saisies : rien n\'est corrigé automatiquement.';

  @override
  String get syncGapApp => 'APP';

  @override
  String get syncActionAcknowledge => 'Compris';

  @override
  String get syncDoneAcknowledge => 'Écart de solde noté';

  @override
  String get settingsBankExpired => 'Accès expiré';

  @override
  String get syncErrorAuthDenied => 'Authentification refusée';

  @override
  String get syncErrorExpired => 'Accès bancaire expiré';

  @override
  String get syncErrorUnavailable => 'Banque indisponible';

  @override
  String get syncErrorUnexpected => 'Erreur inattendue';

  @override
  String syncImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count opérations importées',
      one: '$count opération importée',
    );
    return '$_temp0';
  }

  @override
  String get settingsLog => 'Journal';

  @override
  String get logTitle => 'Journal';

  @override
  String get logEmpty => 'Le journal est vide';

  @override
  String get logExport => 'Exporter';

  @override
  String get logClear => 'Effacer';

  @override
  String get logClearTitle => 'Effacer le journal ?';

  @override
  String get logClearConfirm => 'Effacer';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelWarning => 'Avertissement';

  @override
  String get logLevelError => 'Erreur';

  @override
  String get logExported => 'Journal exporté';

  @override
  String get labelTitle => 'Libellé';

  @override
  String labelHintEmpty(String name) {
    return 'facultatif · vide : $name';
  }

  @override
  String get labelHintSuggestions => 'suggestions : catégorie, montant, date';

  @override
  String get labelClearTooltip => 'Effacer le libellé';

  @override
  String get labelSuggestionsSemantics => 'Libellés suggérés';

  @override
  String get labelFieldSemantics => 'Libellé';

  @override
  String get settingsAutoBackup => 'Sauvegarde automatique';

  @override
  String get autoBackupOff => 'Désactivée';

  @override
  String get autoBackupDaily => 'Chaque jour';

  @override
  String get autoBackupWeekly => 'Chaque semaine';

  @override
  String get autoBackupDestination => 'Dossier sur le téléphone';

  @override
  String get autoBackupChooseFolder => 'Choisir un dossier';

  @override
  String get autoBackupNow => 'Sauvegarder maintenant';

  @override
  String get autoBackupNotice =>
      'Contient vos opérations, sans les secrets bancaires. Les 10 dernières sont gardées.';

  @override
  String autoBackupLastToday(String time) {
    return 'dernière aujourd\'hui $time';
  }

  @override
  String autoBackupLastOn(String date, String time) {
    return 'dernière $date $time';
  }

  @override
  String get autoBackupNever => 'aucune sauvegarde pour l\'instant';

  @override
  String autoBackupLastFailure(String reason) {
    return 'Dernier échec : $reason';
  }

  @override
  String get autoBackupDone => 'Sauvegarde effectuée';

  @override
  String autoBackupFailed(String reason) {
    return 'Sauvegarde automatique impossible : $reason';
  }

  @override
  String get autoBackupReasonFolderNotFound =>
      'Dossier introuvable : choisissez-le de nouveau';

  @override
  String get autoBackupReasonOther => 'écriture impossible';

  @override
  String get gapTitle => 'Correction d\'écart';

  @override
  String get gapAppBalance => 'Solde app';

  @override
  String get gapBankBalance => 'Solde banque';

  @override
  String get gapGapLabel => 'Écart';

  @override
  String get gapAppHigher => 'L\'app affiche plus que la banque';

  @override
  String get gapBankHigher => 'La banque affiche plus que l\'app';

  @override
  String gapStatusOpen(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n points à traiter',
      one: '$n point à traiter',
    );
    return '$_temp0';
  }

  @override
  String get gapStatusDone => 'Écart expliqué';

  @override
  String gapPartMissing(int n) {
    return 'Manquantes dans l\'app · $n';
  }

  @override
  String get gapPartMissingHint => 'La banque les a enregistrées, pas l\'app';

  @override
  String gapPartAbsent(int n) {
    return 'Absentes de la banque · $n';
  }

  @override
  String get gapPartAbsentHint => 'Saisies sans trace à la banque';

  @override
  String gapPartPending(int n) {
    return 'En attente à la banque · $n';
  }

  @override
  String get gapPartPendingHint => 'Récentes : la banque a du retard';

  @override
  String get gapPartBefore => 'Avant la période';

  @override
  String get gapPartBeforeHint => 'Opérations plus anciennes, hors de la vue';

  @override
  String gapUnexplained(String amount) {
    return '$amount restent inexpliqués';
  }

  @override
  String get gapNoOlderHistory =>
      'La banque ne fournit pas d\'historique plus ancien';

  @override
  String gapAdjustButton(String amount) {
    return 'Ajuster de $amount';
  }

  @override
  String get gapAdjustLabel => 'Ajustement de solde';

  @override
  String get gapAdjustTitle => 'Ajustement de solde';

  @override
  String gapAdjustBody(String amount) {
    return 'Une opération de $amount datée d\'aujourd\'hui sera créée. Elle compte comme une opération ordinaire.';
  }

  @override
  String get gapAdjustCategory => 'Catégorie';

  @override
  String get gapAdjustCancel => 'Annuler';

  @override
  String get gapAdjustConfirm => 'Ajuster';

  @override
  String get gapFinish => 'Terminer · écart expliqué';

  @override
  String syncDoneExplained(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Écart expliqué · $n saisies en attente à la banque',
      one: 'Écart expliqué · $n saisie en attente à la banque',
      zero: 'Écart expliqué',
    );
    return '$_temp0';
  }

  @override
  String gapProgress(int done, int total, String since) {
    return '$done / $total opérations pointées · depuis le $since';
  }

  @override
  String get gapPeriod => 'Période';

  @override
  String get gapPeriodBack => 'Remonter d\'un mois';

  @override
  String get gapTolerance => 'Décalage toléré';

  @override
  String gapToleranceDays(int n) {
    return '± $n j';
  }

  @override
  String get gapFilterTodo => 'À traiter';

  @override
  String get gapFilterPending => 'En attente';

  @override
  String get gapFilterDone => 'Pointées';

  @override
  String get gapEmptyTodo => 'Rien à traiter';

  @override
  String get gapEmptyPending => 'Aucune opération en attente';

  @override
  String get gapEmptyDone => 'Aucune opération pointée';

  @override
  String get gapConfirm => 'C\'est la même';

  @override
  String get gapReject => 'Pas la même';

  @override
  String get gapConfirmAll => 'Tout confirmer';

  @override
  String get gapUnlink => 'Délier';

  @override
  String gapOffset(String days) {
    return 'banque $days j';
  }

  @override
  String gapSameAmountAt(int n) {
    return 'Une saisie de même montant existe à $n j';
  }

  @override
  String get gapKindToConfirm => 'À confirmer';

  @override
  String get gapKindPointed => 'Pointée';

  @override
  String get gapKindConfirmed => 'Validée par la banque';

  @override
  String get gapKindMissing => 'Manquante dans l\'app';

  @override
  String get gapKindAbsent => 'Absente de la banque';

  @override
  String get gapKindPending => 'En attente';

  @override
  String get gapExplainToConfirm =>
      'Même montant, libellés différents : est-ce la même opération ?';

  @override
  String get gapExplainPointed =>
      'Même montant et libellé proche : pointée d\'office.';

  @override
  String get gapExplainConfirmed => 'Déjà liée à la transaction de la banque.';

  @override
  String get gapExplainMissing => 'La banque l\'a enregistrée, pas l\'app.';

  @override
  String get gapExplainAbsent => 'Saisie sans trace à la banque.';

  @override
  String get gapExplainPending => 'Récente : la banque a du retard.';

  @override
  String get gapErrorHint => 'Renouvelle l\'accès pour pointer ce compte.';

  @override
  String get syncActionFixGap => 'Corriger l\'écart';

  @override
  String get accountPointWithBank => 'Pointer avec la banque';

  @override
  String gapActionAdd(String category) {
    return 'Ajouter · $category';
  }

  @override
  String get gapActionAssociate => 'Associer…';

  @override
  String get gapActionOtherAccount => 'Autre compte';

  @override
  String get gapActionAssociateHere => 'Associer ici';

  @override
  String get gapPickBank => 'Associer cette transaction à une saisie';

  @override
  String get gapPickEntry => 'Associer cette saisie à une transaction';

  @override
  String get gapCategorySheetTitle => 'Catégorie';

  @override
  String get gapCompareSameDay => 'Même montant · même jour';

  @override
  String gapCompareSameAmount(String n) {
    return 'Même montant · $n j de décalage';
  }

  @override
  String gapCompareGap(String amount) {
    return 'Écart de $amount · la saisie prendra le montant de la banque';
  }

  @override
  String gapToastAdded(String label, String category) {
    return '$label ajoutée dans $category et pointée';
  }

  @override
  String get gapPickHint =>
      'Toutes les opérations du compte, les plus proches en montant puis en date d\'abord. Une opération déjà liée perd son lien.';

  @override
  String gapPickMore(int n) {
    return 'Voir $n autres opérations';
  }

  @override
  String get gapBadgeLinked => 'Déjà liée';

  @override
  String get gapBadgeOutOfPeriod => 'Hors période';

  @override
  String gapLinkedToBank(String label, String date) {
    return 'Liée à $label du $date : ce lien sera défait, la transaction redeviendra manquante.';
  }

  @override
  String gapLinkedToEntry(String label, String date) {
    return 'Liée à la saisie « $label » du $date : ce lien sera défait, la saisie redeviendra absente ou en attente.';
  }

  @override
  String get gapActionAssociateOther => 'Associer à une autre…';

  @override
  String get gapToastRelinked => 'Associée et pointée · ancien lien défait';

  @override
  String gapToastRelinkedCorrected(String amount) {
    return 'Montant corrigé à $amount et pointée · ancien lien défait';
  }

  @override
  String get gapToastLinked => 'Associée et pointée';

  @override
  String gapToastCorrected(String amount) {
    return 'Montant corrigé à $amount';
  }

  @override
  String gapToastMoved(String account) {
    return 'Déplacée vers $account';
  }

  @override
  String get gapToastDeleted => 'Opération supprimée';

  @override
  String get gapMoveConflict =>
      'Cette opération est la moitié d\'un virement avec ce compte.';

  @override
  String get associationsTitle => 'Associations';

  @override
  String associationsCardSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions bancaires non saisies',
      one: '$count transaction bancaire non saisie',
    );
    return '$_temp0';
  }

  @override
  String get associationsCardAllLinked =>
      'Toutes les transactions bancaires sont liées';

  @override
  String associationsPillOpen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count non saisies',
      one: '$count non saisie',
    );
    return '$_temp0';
  }

  @override
  String get associationsPillDone => 'Tout est lié';

  @override
  String associationsSubtitle(String when) {
    return 'Historique de la banque · dernière synchro $when';
  }

  @override
  String associationsWhenToday(String time) {
    return 'aujourd\'hui $time';
  }

  @override
  String associationsWhenOn(String date, String time) {
    return '$date $time';
  }

  @override
  String get associationsNever => 'jamais';

  @override
  String get associationsSearchHint => 'Rechercher un libellé bancaire';

  @override
  String get associationsFilterAll => 'Toutes';

  @override
  String get associationsFilterUnentered => 'Non saisies';

  @override
  String get associationsFilterLinked => 'Liées';

  @override
  String associationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions · banque',
      one: '$count transaction · banque',
    );
    return '$_temp0';
  }

  @override
  String associationsLinkedCount(int linked, int total) {
    return '$linked / $total liées';
  }

  @override
  String get associationsNotEntered => 'non saisie dans l\'app';

  @override
  String get associationsNotEnteredLabel => 'Non saisie dans l\'app';

  @override
  String associationsLinkedTo(String label) {
    return 'Liée à « $label »';
  }

  @override
  String get associationsEmptyUnentered =>
      'Toutes les transactions bancaires sont saisies.';

  @override
  String get associationsEmpty => 'Aucune transaction';

  @override
  String get associationsHelp =>
      'Touchez une transaction bancaire pour l\'associer à une opération de l\'app. Une opération associée garde sa date ; si son montant diffère de la banque, l\'app propose de le corriger.';

  @override
  String get associationsDrawerTitle => 'Transaction bancaire';

  @override
  String get drawerBankTag => 'BANQUE';

  @override
  String get drawerLinkedTag => 'LIÉE';

  @override
  String drawerBankMeta(String date, String account, String reference) {
    return '$date · $account · Réf. $reference';
  }

  @override
  String drawerLinkedMeta(
    String date,
    String shift,
    String account,
    String amount,
  ) {
    return '$date ($shift) · $account · $amount';
  }

  @override
  String get drawerShiftSame => 'même jour';

  @override
  String drawerShiftDays(String value) {
    return '$value j';
  }

  @override
  String get drawerUnlink => 'Délier';

  @override
  String get drawerAuto => 'Lier automatiquement';

  @override
  String drawerAutoSub(String label, String date, String shift, String amount) {
    return '« $label » · $date ($shift) · $amount';
  }

  @override
  String get drawerAutoElsewhere =>
      ' · déjà liée ailleurs : l\'ancien lien sera défait';

  @override
  String get drawerAutoNone =>
      'Aucune opération du même montant à 3 jours près : choisissez-la dans la liste';

  @override
  String get drawerAutoDone => 'Déjà liée à l\'opération la plus probable';

  @override
  String get drawerChoose => 'Choisir une opération';

  @override
  String get drawerChooseSub =>
      'Toutes les opérations de l\'app, même celles déjà liées';

  @override
  String get drawerAdd => 'Ajouter comme nouvelle opération';

  @override
  String drawerAddSub(
    String category,
    String origin,
    String amount,
    String date,
  ) {
    return '$category ($origin) · $amount · $date, modifiable ensuite';
  }

  @override
  String drawerOriginRule(String pattern) {
    return 'règle $pattern';
  }

  @override
  String get drawerOriginFallback => 'par défaut';

  @override
  String get drawerAddLinked =>
      'Déjà liée : déliez-la pour en faire une nouvelle opération';

  @override
  String get drawerNote =>
      'Automatique : même montant, au plus 3 jours d\'écart avant ou après, même sur le mois précédent ; la plus proche en date l\'emporte.';

  @override
  String get drawerBack => 'Retour aux options';

  @override
  String get drawerSearchHint => 'Rechercher une opération';

  @override
  String get drawerPickNote =>
      'Une opération déjà liée perd son ancien lien. Si le montant diffère, vous confirmez la correction avant de lier.';

  @override
  String get drawerPickEmpty => 'Aucune opération';

  @override
  String get drawerSameAmount => 'même montant';

  @override
  String drawerLinkedToBank(String label) {
    return 'liée à $label';
  }

  @override
  String get drawerLinkedHere => 'liée à cette transaction';

  @override
  String get drawerMismatchTitle => 'Montants différents';

  @override
  String drawerMismatchBody(String label, String app, String bank, String gap) {
    return '« $label » vaut $app dans l\'app et $bank à la banque (écart $gap). En liant, l\'opération de l\'app sera corrigée à $bank.';
  }

  @override
  String get drawerMismatchConfirm => 'Lier et corriger';

  @override
  String drawerToastLinked(String label) {
    return '« $label » liée';
  }

  @override
  String drawerToastCorrected(String amount) {
    return ' · montant corrigé à $amount';
  }

  @override
  String get drawerToastReplaced => ' · ancien lien défait';

  @override
  String drawerToastUnlinked(String label) {
    return '« $label » déliée de la banque';
  }

  @override
  String drawerToastAdded(String label, String category) {
    return '« $label » ajoutée dans $category et liée';
  }

  @override
  String get drawerUndo => 'Annuler';
}
