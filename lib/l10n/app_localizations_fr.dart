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
  String get syncCounterRules => 'Règles';

  @override
  String get syncNow => 'Synchroniser maintenant';

  @override
  String get syncRunning => 'Synchronisation…';

  @override
  String get syncBank => 'BANQUE';

  @override
  String get syncEntry => 'SAISIE';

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
      'Dans le control panel d\'Enable Banking : créez une application, choisissez de fournir votre propre clé publique, importez le certificat partagé, validez par « Register », puis copiez l\'id de l\'application.';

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
  String get syncGapApp => 'Solde app';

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
  String get syncActionFixGap => 'Corriger l\'écart';

  @override
  String get gapAdjustLabel => 'Ajustement de solde';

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

  @override
  String get syncCounterUnentered => 'Non saisies';

  @override
  String get syncGapBankLabel => 'Solde banque';

  @override
  String get syncGapPending => 'En attente';

  @override
  String get syncGapAbsent => 'Introuvables';

  @override
  String get syncGapUnentered => 'Non saisies';

  @override
  String syncGapPendingHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n saisies attendent leur transaction à la banque',
      one: '$n saisie attend sa transaction à la banque',
    );
    return '$_temp0';
  }

  @override
  String syncGapAbsentHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n saisies introuvables à la banque',
      one: '$n saisie introuvable à la banque',
    );
    return '$_temp0';
  }

  @override
  String syncGapUnenteredHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n transactions bancaires non saisies',
      one: '$n transaction bancaire non saisie',
    );
    return '$_temp0';
  }

  @override
  String syncGapMore(String amount) {
    return 'L\'app affiche $amount de plus que la banque. Associez les transactions pour l\'expliquer, ou corrigez l\'écart.';
  }

  @override
  String syncGapLess(String amount) {
    return 'L\'app affiche $amount de moins que la banque. Associez les transactions pour l\'expliquer, ou corrigez l\'écart.';
  }

  @override
  String get syncGapEqual =>
      'Les soldes de l\'app et de la banque sont identiques.';

  @override
  String syncGapFixed(String amount) {
    return 'Écart corrigé · ajustement de $amount';
  }

  @override
  String get syncAdjustPill => 'Ajustement de solde';

  @override
  String get syncAdjustTitle => 'Corriger l\'écart ?';

  @override
  String syncAdjustSub(String category, String account) {
    return '$category · $account · aujourd\'hui';
  }

  @override
  String syncAdjustBody(String account, String balance) {
    return 'Cette opération sera créée pour aligner le $account sur la banque ($balance).';
  }

  @override
  String syncAdjustRemaining(int unentered, int absent, int pending) {
    return 'Il reste $unentered non saisies, $absent introuvables, $pending en attente : associez-les d\'abord si elles expliquent l\'écart.';
  }

  @override
  String get syncAdjustConfirm => 'Créer l\'ajustement';

  @override
  String syncAdjustToast(String amount, String category) {
    return 'Ajustement de $amount ajouté dans $category';
  }

  @override
  String get drawerMismatchBadge => 'Écart de montant';

  @override
  String get bankDeleteButton => 'Supprimer de l\'historique';

  @override
  String get bankDeleteBadge => 'Historique de la banque';

  @override
  String get bankDeleteTitle => 'Supprimer de l\'historique ?';

  @override
  String get bankDeleteConfirm => 'Supprimer';

  @override
  String get bankDeleteMessage =>
      'La transaction disparaît de l\'historique de l\'app, pas de la banque. Une prochaine synchro peut la remettre si la banque la renvoie encore.';

  @override
  String bankDeleteMessageLinked(String label) {
    return 'La transaction disparaît de l\'historique de l\'app, pas de la banque. « $label » est conservée et déliée. Une prochaine synchro peut la remettre si la banque la renvoie encore.';
  }

  @override
  String get bankDeleteToast => 'Transaction supprimée de l\'historique';

  @override
  String get bankPurgeTooltip => 'Supprimer l\'historique sur une période';

  @override
  String get bankPurgeTitle => 'Supprimer l\'historique';

  @override
  String bankPurgeSubtitle(String account) {
    return 'Transactions bancaires conservées dans l\'app · $account';
  }

  @override
  String get bankPurgeAllAccounts => 'tous les comptes';

  @override
  String get bankPurgeFrom => 'Du';

  @override
  String get bankPurgeTo => 'Au';

  @override
  String bankPurgeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions bancaires',
      one: '$count transaction bancaire',
    );
    return '$_temp0';
  }

  @override
  String get bankPurgeNone => 'Aucune transaction sur cette période';

  @override
  String get bankPurgeNoneHint => 'Changez les dates ou le compte';

  @override
  String bankPurgeBreakdown(int linked, int unentered) {
    String _temp0 = intl.Intl.pluralLogic(
      linked,
      locale: localeName,
      other: '$linked liées',
      one: '$linked liée',
      zero: 'aucune liée',
    );
    String _temp1 = intl.Intl.pluralLogic(
      unentered,
      locale: localeName,
      other: '$unentered non saisies',
      one: '$unentered non saisie',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get bankPurgeNote =>
      'Les opérations de l\'app ne sont jamais supprimées : celles liées à ces transactions sont seulement déliées.';

  @override
  String bankPurgeButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '$count transaction',
    );
    return 'Supprimer $_temp0';
  }

  @override
  String bankPurgeAskTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions bancaires',
      one: '$count transaction bancaire',
    );
    return 'Supprimer $_temp0 ?';
  }

  @override
  String bankPurgeAskMessage(String period, int linked) {
    String _temp0 = intl.Intl.pluralLogic(
      linked,
      locale: localeName,
      other: ' ; $linked opérations liées sont conservées et déliées',
      one: ' ; $linked opération liée est conservée et déliée',
      zero: '',
    );
    return '$period. Elles disparaissent de l\'historique de l\'app, pas de la banque$_temp0. Une prochaine synchro peut remettre celles que la banque renvoie encore.';
  }

  @override
  String bankPurgePeriod(String from, String to, String account) {
    return 'Du $from au $to · $account';
  }

  @override
  String bankPurgeToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions supprimées',
      one: '$count transaction supprimée',
    );
    return '$_temp0 de l\'historique';
  }

  @override
  String get shiftSheetTitle => 'Prochaine échéance';

  @override
  String shiftSheetDue(String label, String date) {
    return '$label · prévue le $date';
  }

  @override
  String get shiftScopeOne => 'Cette échéance';

  @override
  String get shiftScopeSeries => 'Toute la série';

  @override
  String shiftEffectUnchanged(String date) {
    return 'Date inchangée : le $date';
  }

  @override
  String shiftEffectOne(String from, String to) {
    return 'Seulement le $from → le $to';
  }

  @override
  String shiftEffectOneNoteMonthly(int day) {
    return 'Les échéances suivantes restent le $day de chaque mois.';
  }

  @override
  String get shiftEffectOneNote => 'Les échéances suivantes ne bougent pas.';

  @override
  String shiftEffectSeriesMonthly(String date, int day) {
    return 'À partir du $date : le $day de chaque mois';
  }

  @override
  String shiftEffectSeries(String date) {
    return 'À partir du $date';
  }

  @override
  String get shiftEffectSeriesNote =>
      'Toutes les échéances à venir suivent la nouvelle date. Les opérations déjà créées ne bougent pas.';

  @override
  String get shiftEffectLastDay =>
      'Les mois plus courts, l\'échéance tombe le dernier jour du mois.';

  @override
  String shiftEffectOnce(String date) {
    return 'Nouvelle échéance : le $date';
  }

  @override
  String shiftHintOne(String from) {
    return 'décalée du $from · les suivantes ne bougent pas';
  }

  @override
  String shiftHintSeries(String date) {
    return 'série décalée à partir du $date';
  }

  @override
  String shiftSavedOne(String from, String to) {
    return 'Échéance du $from décalée au $to · les suivantes ne bougent pas';
  }

  @override
  String shiftSavedSeries(String date) {
    return 'Échéances décalées à partir du $date · prévisions mises à jour';
  }

  @override
  String scheduledShifted(String date, String account) {
    return 'Décalée · prévue le $date · $account';
  }

  @override
  String get settingsBankHelp => 'Comment connecter ma banque ?';

  @override
  String get bankHelpLink => 'Aide pas à pas pour connecter ma banque';

  @override
  String get bankHelpTitle => 'Connecter votre banque';

  @override
  String bankHelpProgress(int done) {
    return '$done / 6 étapes';
  }

  @override
  String get bankHelpComplete => 'Terminé';

  @override
  String get bankHelpIntro =>
      'La connexion se fait en six étapes, en partie dans l\'app et en partie dans le Control Panel d\'Enable Banking. Comptez environ dix minutes, une seule fois.';

  @override
  String get bankHelpDone => 'C\'est fait · étape suivante';

  @override
  String get bankHelpStep1Title => 'Créer un compte Enable Banking';

  @override
  String get bankHelpStep1Where => 'Sur enablebanking.com';

  @override
  String get bankHelpStep1Body =>
      'Connectez-vous avec votre e-mail : le compte est créé à la première connexion, par un lien reçu par e-mail. C\'est gratuit pour vos propres comptes.';

  @override
  String get bankHelpStep1Action => 'Ouvrir le Control Panel';

  @override
  String get bankHelpStep2Title => 'Générer la clé dans l\'app';

  @override
  String get bankHelpStep2Where => 'Dans l\'app';

  @override
  String get bankHelpStep2Body =>
      'Touchez « Générer et sauvegarder », choisissez une phrase de passe de 12 caractères au moins, puis « Partager le certificat ».';

  @override
  String get bankHelpStep2Action => 'Ouvrir la configuration';

  @override
  String get bankHelpStep3Title => 'Déclarer l\'application';

  @override
  String get bankHelpStep3Where => 'Control Panel › API applications';

  @override
  String get bankHelpStep3Body =>
      'Créez une application, renseignez les champs ci-dessous, puis validez par « Register ».';

  @override
  String get bankHelpField1 => 'Environnement : Production';

  @override
  String get bankHelpField2 => 'Nom : celui que vous voulez';

  @override
  String get bankHelpField3 =>
      'Description : visible au moment du consentement';

  @override
  String get bankHelpField4 =>
      'Clé : fournissez votre propre clé publique, le certificat de l\'étape 2, et non « Generate in the browser »';

  @override
  String get bankHelpField5 => 'URL de redirection';

  @override
  String get bankHelpField6 => 'Politique de confidentialité';

  @override
  String get bankHelpField7 => 'Conditions d\'utilisation';

  @override
  String get bankHelpField8 => 'E-mail de protection des données : le vôtre';

  @override
  String get bankHelpCopy => 'Copier';

  @override
  String get bankHelpCopiedRedirect => 'URL de redirection copiée';

  @override
  String get bankHelpCopiedPrivacy =>
      'URL de la politique de confidentialité copiée';

  @override
  String get bankHelpCopiedTerms => 'URL des conditions d\'utilisation copiée';

  @override
  String get bankHelpStep4Title => 'Activer en liant ses comptes';

  @override
  String get bankHelpStep4Where => 'Control Panel › votre application';

  @override
  String get bankHelpStep4Body =>
      'Une application de production commence « Inactive ». Touchez « Activate by linking accounts » : elle passe « Active » en mode restreint, limitée aux comptes liés.';

  @override
  String get bankHelpStep4Tip =>
      'Ce lien n\'autorise que ces comptes. La connexion de l\'app se fait à l\'étape 6.';

  @override
  String get bankHelpStep5Title => 'Saisir l\'id d\'application';

  @override
  String get bankHelpStep5Where => 'Dans l\'app';

  @override
  String get bankHelpStep5Body =>
      'Copiez l\'id de l\'application dans le Control Panel (un UUID de 36 caractères) et saisissez-le dans la feuille de configuration.';

  @override
  String get bankHelpStep5Action => 'Ouvrir la configuration';

  @override
  String get bankHelpStep6Title => 'Ajouter sa banque';

  @override
  String get bankHelpStep6Where => 'Dans l\'app';

  @override
  String get bankHelpStep6Body =>
      'Touchez « Ajouter une banque », choisissez-la, puis associez ses comptes à ceux de l\'app. L\'accès dure jusqu\'à 180 jours, selon la banque.';

  @override
  String get bankHelpStep6Action => 'Ajouter une banque';

  @override
  String get bankHelpFaqTitle => 'En cas de souci';

  @override
  String get bankHelpFaq1Q => 'Ma banque n\'apparaît pas dans la liste';

  @override
  String get bankHelpFaq1A =>
      'Cherchez-la par son nom commercial et vérifiez le pays. Si elle manque toujours, Enable Banking ne la prend pas encore en charge.';

  @override
  String get bankHelpFaq2Q => 'Je reste sur la page de retour';

  @override
  String get bankHelpFaq2A =>
      'Touchez « Ouvrir Budget » sur cette page. Si rien ne se passe, vérifiez que l\'URL de redirection du Control Panel est exactement celle de l\'étape 3.';

  @override
  String get bankHelpFaq3Q => 'La clé est à régénérer';

  @override
  String get bankHelpFaq3A =>
      'Si le téléphone a changé ses empreintes ou son code, la clé devient inutilisable. Dans Réglages › Connexion bancaire, régénérez-la, puis refaites les étapes 3 à 5.';

  @override
  String get bankHelpFaq4Q => 'L\'accès a expiré';

  @override
  String get bankHelpFaq4A =>
      'L\'accès bancaire dure jusqu\'à 180 jours. Dans Réglages › Connexion bancaire, touchez « Renouveler » pour le prolonger.';

  @override
  String get bankHelpFaq5Q => 'Pourquoi l\'empreinte à chaque synchro ?';

  @override
  String get bankHelpFaq5A =>
      'La clé qui signe les demandes est protégée par votre empreinte ou votre code : personne d\'autre ne peut synchroniser vos comptes depuis ce téléphone.';

  @override
  String get bankHelpFooter =>
      'Lecture seule : aucun paiement n\'est possible. L\'app ne voit jamais vos identifiants bancaires.';

  @override
  String get savingsAccountTitle => 'Compte d\'épargne';

  @override
  String get savingsAccountHint =>
      'Ce qui entre sur ce compte compte comme mis de côté dans Statistiques › Épargne.';

  @override
  String get jointAccountTitle => 'Compte joint';

  @override
  String get jointAccountHint =>
      'Chaque opération de ce compte indique qui l\'a faite.';

  @override
  String get personMe => 'Moi';

  @override
  String get personOther => 'L\'autre';

  @override
  String get doneByTitle => 'Fait par';

  @override
  String get doneByUnset => 'à préciser';

  @override
  String doneBySemantics(String name) {
    return 'Fait par $name';
  }

  @override
  String get jointShareEntry => 'Partager avec un autre téléphone';

  @override
  String jointSharedWith(String name) {
    return 'Partagé avec $name';
  }

  @override
  String jointCardUpToDate(String name) {
    return 'Partagé avec $name · à jour';
  }

  @override
  String jointCardOffline(String name) {
    return 'Partagé avec $name · hors ligne';
  }

  @override
  String jointCardToChoose(String name, int count) {
    return 'Partagé avec $name · $count à choisir';
  }

  @override
  String jointCardUpdate(String name) {
    return 'Partagé avec $name · mise à jour requise';
  }

  @override
  String jointEntry(String name) {
    return 'Téléphone de $name';
  }

  @override
  String jointEntrySynced(String name, String time) {
    return 'Téléphone de $name · synchro $time';
  }

  @override
  String jointEntryNotFound(String name) {
    return 'Téléphone de $name · introuvable';
  }

  @override
  String get jointStatusUpToDate => 'À jour';

  @override
  String get jointStatusOffline => 'Hors ligne';

  @override
  String jointStatusToChoose(int count) {
    return '$count à choisir';
  }

  @override
  String get jointStatusUpdate => 'Mise à jour requise';

  @override
  String get jointIntroTitle => 'Le même compte joint sur deux téléphones';

  @override
  String get jointIntroBody =>
      'Ce que l\'un saisit apparaît chez l\'autre. Les téléphones se parlent directement, sans serveur, quand Budget est ouvert sur les deux et qu\'ils sont sur le même Wi-Fi.';

  @override
  String get jointShowQr => 'Afficher mon QR code';

  @override
  String get jointScan => 'Scanner le QR code de l\'autre';

  @override
  String jointPhoneOf(String name) {
    return 'Téléphone de $name';
  }

  @override
  String jointLastSync(String when) {
    return 'Dernière synchro $when';
  }

  @override
  String get jointNever => 'jamais';

  @override
  String jointWhenToday(String time) {
    return 'aujourd\'hui $time';
  }

  @override
  String jointWhenYesterday(String time) {
    return 'hier $time';
  }

  @override
  String jointWhenOn(String date, String time) {
    return 'le $date à $time';
  }

  @override
  String jointNotFoundTitle(String name) {
    return 'Téléphone de $name introuvable.';
  }

  @override
  String get jointNotFoundBody =>
      'Ouvrez Budget sur les deux téléphones, sur le même Wi-Fi.';

  @override
  String jointWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count modifications partiront à la prochaine synchro.',
      one: '$count modification partira à la prochaine synchro.',
    );
    return '$_temp0';
  }

  @override
  String get jointSyncNow => 'Synchroniser maintenant';

  @override
  String get jointSyncing => 'Synchronisation…';

  @override
  String get jointAutoNote =>
      'Automatique à l\'ouverture et après chaque modification, quand Budget est ouvert sur les deux téléphones, sur le même Wi-Fi.';

  @override
  String get jointToChoose => 'À choisir';

  @override
  String get jointSharedTitle => 'Ce qui est partagé';

  @override
  String get jointSharedBody =>
      'Les opérations du compte joint, qui les a faites et leur catégorie, ses paiements programmés, son solde et son budget.';

  @override
  String get jointPrivateTitle => 'Ce qui ne part jamais';

  @override
  String get jointPrivateBody =>
      'Vos autres comptes, leur nom et leur solde, vos budgets par catégorie et votre accès à la banque. Un virement depuis un compte personnel arrive sans dire lequel.';

  @override
  String get jointStop => 'Arrêter le partage';

  @override
  String get jointStopTitle => 'Arrêter le partage ?';

  @override
  String get jointStopBody =>
      'Chaque téléphone garde sa copie du compte joint, mais les changements ne passent plus de l\'un à l\'autre. Pour reprendre, il faudra associer les téléphones à nouveau.';

  @override
  String get jointStopOk => 'Arrêter';

  @override
  String get jointSynced => 'Compte joint à jour sur les deux téléphones';

  @override
  String jointNotFoundToast(String name) {
    return 'Téléphone de $name introuvable';
  }

  @override
  String get jointStopped => 'Partage arrêté · vos opérations restent ici';

  @override
  String jointShared(String name) {
    return 'Compte joint partagé avec $name';
  }

  @override
  String get jointCancelled => 'Association annulée · rien n\'a été partagé';

  @override
  String get jointFailed => 'Association impossible';

  @override
  String get jointScannerUnavailable => 'Lecteur de QR code indisponible';

  @override
  String get jointStopFirst => 'Arrêtez d\'abord le partage';

  @override
  String get jointUpdate =>
      'Les deux téléphones n\'ont pas la même version de Budget. Mettez l\'application à jour sur les deux : la synchro reprendra.';

  @override
  String get jointQrTitle => 'Mon QR code';

  @override
  String get jointQrSub =>
      'Sur l\'autre téléphone : Budget › Comptes › crayon du compte › Compte joint › Partager › Scanner. Les deux doivent être sur le même Wi-Fi.';

  @override
  String get jointQrSemantics => 'QR code à scanner';

  @override
  String get jointQrWaiting => 'En attente de l\'autre téléphone…';

  @override
  String get jointCodeTitle => 'Le même code sur les deux ?';

  @override
  String get jointCodeSub =>
      'Comparez avec l\'autre téléphone. Des codes identiques prouvent que personne ne s\'est glissé entre les deux.';

  @override
  String get jointCodeNo => 'Codes différents';

  @override
  String get jointCodeYes => 'C\'est le même';

  @override
  String get jointFinishingTitle => 'Association en cours';

  @override
  String get jointFinishingSub => 'Terminez sur l\'autre téléphone.';

  @override
  String get jointMergeTitle => 'Où mettre le compte joint ?';

  @override
  String jointMergeSub(String name, String account) {
    return '$name partage « $account ».';
  }

  @override
  String get jointMergeSubKnown => 'Vous l\'avez déjà sur ce téléphone.';

  @override
  String get jointAccountsGroup => 'Compte de ce téléphone';

  @override
  String jointMergeWith(String name) {
    return 'Réunir avec mon $name';
  }

  @override
  String get jointMergeWithSub =>
      'les opérations identiques n\'en font plus qu\'une';

  @override
  String get jointMergeNew => 'Créer un nouveau compte';

  @override
  String jointMergeNewSub(String name) {
    return 'Mon $name actuel reste à part, non partagé';
  }

  @override
  String get jointSumMerged => 'Opérations réunies (même date, même montant)';

  @override
  String jointSumReceived(String name) {
    return 'Reçues de $name';
  }

  @override
  String jointSumSent(String name) {
    return 'Envoyées à $name';
  }

  @override
  String get jointShareButton => 'Partager ce compte';

  @override
  String get jointConflictAmount => 'Montant différent sur les deux téléphones';

  @override
  String get jointConflictDate => 'Date différente sur les deux téléphones';

  @override
  String get jointConflictLabel => 'Libellé différent sur les deux téléphones';

  @override
  String get jointConflictCategory =>
      'Catégorie différente sur les deux téléphones';

  @override
  String get jointConflictPerson =>
      'Personne différente sur les deux téléphones';

  @override
  String get jointConflictOther => 'Réglage différent sur les deux téléphones';

  @override
  String jointConflictDeletedThere(String record) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment': 'Supprimé sur l\'autre téléphone, modifié ici',
      'other': 'Supprimée sur l\'autre téléphone, modifiée ici',
    });
    return '$_temp0';
  }

  @override
  String jointConflictDeletedHere(String record) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment': 'Supprimé ici, modifié sur l\'autre téléphone',
      'other': 'Supprimée ici, modifiée sur l\'autre téléphone',
    });
    return '$_temp0';
  }

  @override
  String get jointConflictAmountSub =>
      'Le montant a changé sur les deux téléphones avant la synchro.';

  @override
  String get jointConflictDateSub =>
      'La date a changé sur les deux téléphones avant la synchro.';

  @override
  String get jointConflictLabelSub =>
      'Le libellé a changé sur les deux téléphones avant la synchro.';

  @override
  String get jointConflictCategorySub =>
      'La catégorie a changé sur les deux téléphones avant la synchro.';

  @override
  String get jointConflictPersonSub =>
      'La personne a changé sur les deux téléphones avant la synchro.';

  @override
  String get jointConflictOtherSub =>
      'Le même réglage a changé sur les deux téléphones avant la synchro.';

  @override
  String jointConflictDeletedSub(String record) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment':
          'Supprimé sur un téléphone et modifié sur l\'autre avant la synchro.',
      'other': 'Supprimée sur un téléphone et modifiée sur l\'autre avant la synchro.',
    });
    return '$_temp0';
  }

  @override
  String get jointVersions => 'Version à garder';

  @override
  String get jointThisPhone => 'Ce téléphone';

  @override
  String jointKeepIt(String record) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment': 'Le garder',
      'other': 'La garder',
    });
    return '$_temp0';
  }

  @override
  String jointDeleteIt(String record) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment': 'Le supprimer',
      'other': 'La supprimer',
    });
    return '$_temp0';
  }

  @override
  String jointAtToday(String time) {
    return 'à $time';
  }

  @override
  String jointAtYesterday(String time) {
    return 'hier à $time';
  }

  @override
  String jointAtOn(String date, String time) {
    return 'le $date à $time';
  }

  @override
  String jointChanged(String when) {
    return 'modifié $when';
  }

  @override
  String jointChangedRecord(String when) {
    return 'modifiée $when';
  }

  @override
  String jointDeleted(String record, String when) {
    String _temp0 = intl.Intl.selectLogic(record, {
      'payment': 'supprimé $when',
      'other': 'supprimée $when',
    });
    return '$_temp0';
  }

  @override
  String get jointOn => 'Activé';

  @override
  String get jointOff => 'En pause';

  @override
  String get jointNone => 'Aucun';

  @override
  String get jointKeep => 'Garder cette version';

  @override
  String get jointChoiceBoth => 'Le choix s\'applique aux deux téléphones.';

  @override
  String get jointChooseFirst => 'Choisissez une version';

  @override
  String get jointChoiceApplied => 'Choix appliqué aux deux téléphones';

  @override
  String get jointChoiceKept =>
      'Choix enregistré · il partira à la prochaine synchro';

  @override
  String get sharedLockHint =>
      'L\'autre compte de ce virement n\'est pas sur ce téléphone : le montant, la date et la suppression se changent sur l\'autre.';

  @override
  String backupRestoreSharing(String name) {
    return 'La restauration arrête le partage du compte joint avec $name. Chaque téléphone garde sa copie.';
  }

  @override
  String get homeSyncTooltip => 'Synchronisation';

  @override
  String get statsTabPeople => 'Personnes';

  @override
  String get statsFilterJointTitle => 'Compte joint affiché';

  @override
  String get statsPeopleTitle => 'Dépenses par personne';

  @override
  String statsPeopleCurrentMonth(String month) {
    return '$month · en cours';
  }

  @override
  String get statsPeopleSpentTogether => 'dépensé à deux';

  @override
  String get statsPeopleUnset => 'À préciser';

  @override
  String statsPeopleAsk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Qui a fait ces dépenses ?',
      one: 'Qui a fait cette dépense ?',
    );
    return '$_temp0';
  }

  @override
  String statsPeopleMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Voir les $count autres',
      one: 'Voir $count autre',
    );
    return '$_temp0';
  }

  @override
  String statsPeopleAssignSemantics(String label, String name) {
    return '$label : fait par $name';
  }

  @override
  String statsPeopleAssigned(String label, String name) {
    return '$label · fait par $name';
  }

  @override
  String get statsPeopleUndo => 'Annuler';

  @override
  String get statsPeopleByMonth => 'Mois par mois';

  @override
  String statsPeopleMonthSemantics(String month, String details) {
    return '$month : $details';
  }

  @override
  String statsPeopleMonthHint(String month) {
    return 'Touchez un mois pour voir son détail. $month est en cours.';
  }

  @override
  String get statsPeopleByCategory => 'Par catégorie';

  @override
  String get statsPeopleNoCategory => 'Sans catégorie';

  @override
  String get statsPeopleNote =>
      'D\'après « Fait par » sur chaque dépense du compte joint. Les virements ne comptent pas. Une dépense sans personne reste « À préciser » : elle n\'est jamais attribuée au hasard.';
}
