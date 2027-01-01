import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get appTitle;

  /// No description provided for @monthSpendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses du mois'**
  String get monthSpendingTitle;

  /// No description provided for @navHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get navHome;

  /// No description provided for @navStats.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get navStats;

  /// No description provided for @navAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une opération'**
  String get navAdd;

  /// No description provided for @navAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get navAccounts;

  /// No description provided for @navSync.
  ///
  /// In fr, this message translates to:
  /// **'Synchro'**
  String get navSync;

  /// No description provided for @navTabSemantics.
  ///
  /// In fr, this message translates to:
  /// **'{name}, onglet'**
  String navTabSemantics(String name);

  /// No description provided for @statsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Statistiques'**
  String get statsTitle;

  /// No description provided for @accountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes comptes'**
  String get accountsTitle;

  /// No description provided for @syncTitle.
  ///
  /// In fr, this message translates to:
  /// **'Régularisation'**
  String get syncTitle;

  /// No description provided for @newTransactionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle opération'**
  String get newTransactionTitle;

  /// No description provided for @closeTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Fermer'**
  String get closeTooltip;

  /// No description provided for @segmentExpense.
  ///
  /// In fr, this message translates to:
  /// **'Dépense'**
  String get segmentExpense;

  /// No description provided for @segmentIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenu'**
  String get segmentIncome;

  /// No description provided for @segmentTransfer.
  ///
  /// In fr, this message translates to:
  /// **'Virement'**
  String get segmentTransfer;

  /// No description provided for @dateToday.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In fr, this message translates to:
  /// **'Hier'**
  String get dateYesterday;

  /// No description provided for @categoryOfExpense.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de dépense'**
  String get categoryOfExpense;

  /// No description provided for @categoryOfIncome.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie de revenu'**
  String get categoryOfIncome;

  /// No description provided for @newCategoryButton.
  ///
  /// In fr, this message translates to:
  /// **'+ Nouvelle'**
  String get newCategoryButton;

  /// No description provided for @optionAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte'**
  String get optionAccount;

  /// No description provided for @optionFrom.
  ///
  /// In fr, this message translates to:
  /// **'Depuis'**
  String get optionFrom;

  /// No description provided for @optionTo.
  ///
  /// In fr, this message translates to:
  /// **'Vers'**
  String get optionTo;

  /// No description provided for @optionRepeat.
  ///
  /// In fr, this message translates to:
  /// **'Répétition'**
  String get optionRepeat;

  /// No description provided for @repeatOnce.
  ///
  /// In fr, this message translates to:
  /// **'Une seule fois'**
  String get repeatOnce;

  /// No description provided for @editTransactionTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier l\'opération'**
  String get editTransactionTitle;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette opération ?'**
  String get deleteConfirmTitle;

  /// No description provided for @fixedByBankHint.
  ///
  /// In fr, this message translates to:
  /// **'Montant fixé par la banque'**
  String get fixedByBankHint;

  /// No description provided for @transferNeedsTwoAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Un virement a besoin de deux comptes différents'**
  String get transferNeedsTwoAccounts;

  /// No description provided for @transactionLocked.
  ///
  /// In fr, this message translates to:
  /// **'Cette opération ne peut pas être modifiée'**
  String get transactionLocked;

  /// No description provided for @saveButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get saveButton;

  /// No description provided for @chooseAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un compte'**
  String get chooseAccountTitle;

  /// No description provided for @amountRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un montant'**
  String get amountRequired;

  /// No description provided for @transactionSaved.
  ///
  /// In fr, this message translates to:
  /// **'Opération enregistrée'**
  String get transactionSaved;

  /// No description provided for @transferLabel.
  ///
  /// In fr, this message translates to:
  /// **'Virement'**
  String get transferLabel;

  /// No description provided for @accountNumberMask.
  ///
  /// In fr, this message translates to:
  /// **'•• {number}'**
  String accountNumberMask(String number);

  /// No description provided for @editCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la catégorie'**
  String get editCategoryTitle;

  /// No description provided for @archiveCategoryButton.
  ///
  /// In fr, this message translates to:
  /// **'Archiver'**
  String get archiveCategoryButton;

  /// No description provided for @categoryTypeLocked.
  ///
  /// In fr, this message translates to:
  /// **'Le type d’une catégorie qui a des opérations ne peut pas être changé'**
  String get categoryTypeLocked;

  /// No description provided for @newCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get newCategoryTitle;

  /// No description provided for @nameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom'**
  String get nameLabel;

  /// No description provided for @iconSection.
  ///
  /// In fr, this message translates to:
  /// **'Icône'**
  String get iconSection;

  /// No description provided for @colorSection.
  ///
  /// In fr, this message translates to:
  /// **'Couleur'**
  String get colorSection;

  /// No description provided for @customColorTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Couleur personnalisée'**
  String get customColorTooltip;

  /// No description provided for @colorCodeLabel.
  ///
  /// In fr, this message translates to:
  /// **'Code couleur'**
  String get colorCodeLabel;

  /// No description provided for @okButton.
  ///
  /// In fr, this message translates to:
  /// **'OK'**
  String get okButton;

  /// No description provided for @cancelButton.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get cancelButton;

  /// No description provided for @monthlyBudgetLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget mensuel'**
  String get monthlyBudgetLabel;

  /// No description provided for @perMonthSuffix.
  ///
  /// In fr, this message translates to:
  /// **'€ / mois'**
  String get perMonthSuffix;

  /// No description provided for @createCategoryButton.
  ///
  /// In fr, this message translates to:
  /// **'Créer la catégorie'**
  String get createCategoryButton;

  /// No description provided for @categoryNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Donnez un nom à la catégorie'**
  String get categoryNameRequired;

  /// No description provided for @categoryIcon_courses.
  ///
  /// In fr, this message translates to:
  /// **'Courses'**
  String get categoryIcon_courses;

  /// No description provided for @categoryIcon_restaurant.
  ///
  /// In fr, this message translates to:
  /// **'Restaurant'**
  String get categoryIcon_restaurant;

  /// No description provided for @categoryIcon_transport.
  ///
  /// In fr, this message translates to:
  /// **'Transport'**
  String get categoryIcon_transport;

  /// No description provided for @categoryIcon_maison.
  ///
  /// In fr, this message translates to:
  /// **'Maison'**
  String get categoryIcon_maison;

  /// No description provided for @categoryIcon_vacances.
  ///
  /// In fr, this message translates to:
  /// **'Vacances'**
  String get categoryIcon_vacances;

  /// No description provided for @categoryIcon_voyage.
  ///
  /// In fr, this message translates to:
  /// **'Voyage'**
  String get categoryIcon_voyage;

  /// No description provided for @categoryIcon_cadeau.
  ///
  /// In fr, this message translates to:
  /// **'Cadeau'**
  String get categoryIcon_cadeau;

  /// No description provided for @categoryIcon_vetements.
  ///
  /// In fr, this message translates to:
  /// **'Vêtements'**
  String get categoryIcon_vetements;

  /// No description provided for @categoryIcon_energie.
  ///
  /// In fr, this message translates to:
  /// **'Énergie'**
  String get categoryIcon_energie;

  /// No description provided for @categoryIcon_education.
  ///
  /// In fr, this message translates to:
  /// **'Éducation'**
  String get categoryIcon_education;

  /// No description provided for @categoryIcon_travail.
  ///
  /// In fr, this message translates to:
  /// **'Travail'**
  String get categoryIcon_travail;

  /// No description provided for @categoryIcon_loisirs.
  ///
  /// In fr, this message translates to:
  /// **'Loisirs'**
  String get categoryIcon_loisirs;

  /// No description provided for @colorTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Couleur {n}'**
  String colorTooltip(int n);

  /// No description provided for @repeatWeekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get repeatWeekly;

  /// No description provided for @repeatBiweekly.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les 2 semaines'**
  String get repeatBiweekly;

  /// No description provided for @repeatMonthly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque mois'**
  String get repeatMonthly;

  /// No description provided for @repeatQuarterly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque trimestre'**
  String get repeatQuarterly;

  /// No description provided for @repeatSemiannual.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semestre'**
  String get repeatSemiannual;

  /// No description provided for @repeatYearly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque année'**
  String get repeatYearly;

  /// No description provided for @repeatDaily.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour'**
  String get repeatDaily;

  /// No description provided for @repeatCustomChoice.
  ///
  /// In fr, this message translates to:
  /// **'Tous les X jours…'**
  String get repeatCustomChoice;

  /// No description provided for @repeatEveryLabel.
  ///
  /// In fr, this message translates to:
  /// **'Tous les'**
  String get repeatEveryLabel;

  /// No description provided for @repeatEveryN.
  ///
  /// In fr, this message translates to:
  /// **'Tous les {n} {unit}'**
  String repeatEveryN(int n, String unit);

  /// No description provided for @unitDays.
  ///
  /// In fr, this message translates to:
  /// **'jours'**
  String get unitDays;

  /// No description provided for @unitWeeks.
  ///
  /// In fr, this message translates to:
  /// **'semaines'**
  String get unitWeeks;

  /// No description provided for @unitMonths.
  ///
  /// In fr, this message translates to:
  /// **'mois'**
  String get unitMonths;

  /// No description provided for @repeatEndLabel.
  ///
  /// In fr, this message translates to:
  /// **'Fin'**
  String get repeatEndLabel;

  /// No description provided for @repeatEndNever.
  ///
  /// In fr, this message translates to:
  /// **'Jamais'**
  String get repeatEndNever;

  /// No description provided for @repeatEndOnDate.
  ///
  /// In fr, this message translates to:
  /// **'À une date'**
  String get repeatEndOnDate;

  /// No description provided for @repeatEndAfterCount.
  ///
  /// In fr, this message translates to:
  /// **'Après N fois'**
  String get repeatEndAfterCount;

  /// No description provided for @repeatMinusTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Moins'**
  String get repeatMinusTooltip;

  /// No description provided for @repeatPlusTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Plus'**
  String get repeatPlusTooltip;

  /// No description provided for @repeatMonthEarlierTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Un mois plus tôt'**
  String get repeatMonthEarlierTooltip;

  /// No description provided for @repeatMonthLaterTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Un mois plus tard'**
  String get repeatMonthLaterTooltip;

  /// No description provided for @repeatFewerTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Une de moins'**
  String get repeatFewerTooltip;

  /// No description provided for @repeatMoreTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Une de plus'**
  String get repeatMoreTooltip;

  /// No description provided for @repeatSummaryCount.
  ///
  /// In fr, this message translates to:
  /// **'{base} · {n} fois, dernière le {date}'**
  String repeatSummaryCount(String base, int n, String date);

  /// No description provided for @repeatSummaryUntil.
  ///
  /// In fr, this message translates to:
  /// **'{base} · jusqu\'au {date} ({n} fois)'**
  String repeatSummaryUntil(String base, String date, int n);

  /// No description provided for @repeatNextDates.
  ///
  /// In fr, this message translates to:
  /// **'Prochaines : {dates}'**
  String repeatNextDates(String dates);

  /// No description provided for @validateButton.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get validateButton;

  /// No description provided for @settingsTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTooltip;

  /// No description provided for @settingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Réglages'**
  String get settingsTitle;

  /// No description provided for @settingsPaletteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Palette'**
  String get settingsPaletteTitle;

  /// No description provided for @settingsPaletteName_pastel.
  ///
  /// In fr, this message translates to:
  /// **'Pastel'**
  String get settingsPaletteName_pastel;

  /// No description provided for @settingsPaletteName_ocean.
  ///
  /// In fr, this message translates to:
  /// **'Océan'**
  String get settingsPaletteName_ocean;

  /// No description provided for @settingsPaletteName_sunset.
  ///
  /// In fr, this message translates to:
  /// **'Sunset'**
  String get settingsPaletteName_sunset;

  /// No description provided for @settingsPaletteName_sage.
  ///
  /// In fr, this message translates to:
  /// **'Sauge'**
  String get settingsPaletteName_sage;

  /// No description provided for @settingsCategoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get settingsCategoriesTitle;

  /// No description provided for @settingsAddCategory.
  ///
  /// In fr, this message translates to:
  /// **'+ Ajouter'**
  String get settingsAddCategory;

  /// No description provided for @settingsSyncTitle.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation'**
  String get settingsSyncTitle;

  /// No description provided for @settingsSyncOnLaunch.
  ///
  /// In fr, this message translates to:
  /// **'Synchro au lancement'**
  String get settingsSyncOnLaunch;

  /// No description provided for @settingsBiometricLock.
  ///
  /// In fr, this message translates to:
  /// **'Verrouillage biométrique'**
  String get settingsBiometricLock;

  /// No description provided for @settingsBankAccess.
  ///
  /// In fr, this message translates to:
  /// **'Accès bancaire'**
  String get settingsBankAccess;

  /// No description provided for @settingsNotConfigured.
  ///
  /// In fr, this message translates to:
  /// **'Non configuré'**
  String get settingsNotConfigured;

  /// No description provided for @settingsExpensesGroup.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses · {count}'**
  String settingsExpensesGroup(int count);

  /// No description provided for @settingsIncomeGroup.
  ///
  /// In fr, this message translates to:
  /// **'Revenus · {count}'**
  String settingsIncomeGroup(int count);

  /// No description provided for @allAccountsPill.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes'**
  String get allAccountsPill;

  /// No description provided for @spentInMonth.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé en {month}'**
  String spentInMonth(String month);

  /// No description provided for @ofBudget.
  ///
  /// In fr, this message translates to:
  /// **'sur {amount} de budget'**
  String ofBudget(String amount);

  /// No description provided for @byCategoryTitle.
  ///
  /// In fr, this message translates to:
  /// **'Par catégorie'**
  String get byCategoryTitle;

  /// No description provided for @seeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get seeAll;

  /// No description provided for @percentOfBudget.
  ///
  /// In fr, this message translates to:
  /// **'{percent} % du budget'**
  String percentOfBudget(int percent);

  /// No description provided for @upcomingTitle.
  ///
  /// In fr, this message translates to:
  /// **'À venir ce mois'**
  String get upcomingTitle;

  /// No description provided for @directDebit.
  ///
  /// In fr, this message translates to:
  /// **'Prélèvement'**
  String get directDebit;

  /// No description provided for @latestOperationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dernières opérations'**
  String get latestOperationsTitle;

  /// No description provided for @sourceManual.
  ///
  /// In fr, this message translates to:
  /// **'Manuel'**
  String get sourceManual;

  /// No description provided for @backTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get backTooltip;

  /// No description provided for @transferButton.
  ///
  /// In fr, this message translates to:
  /// **'Virement'**
  String get transferButton;

  /// No description provided for @accountsTotal.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{Total sur {n} compte} other{Total sur {n} comptes}}'**
  String accountsTotal(int n);

  /// No description provided for @syncOkPill.
  ///
  /// In fr, this message translates to:
  /// **'Synchro OK'**
  String get syncOkPill;

  /// No description provided for @addAccountButton.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter un compte'**
  String get addAccountButton;

  /// No description provided for @newAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get newAccountTitle;

  /// No description provided for @editAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le compte'**
  String get editAccountTitle;

  /// No description provided for @editAccountTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get editAccountTooltip;

  /// No description provided for @shortNameLabel.
  ///
  /// In fr, this message translates to:
  /// **'Nom court'**
  String get shortNameLabel;

  /// No description provided for @accountDigitsLabel.
  ///
  /// In fr, this message translates to:
  /// **'4 derniers chiffres'**
  String get accountDigitsLabel;

  /// No description provided for @euroSuffix.
  ///
  /// In fr, this message translates to:
  /// **'€'**
  String get euroSuffix;

  /// No description provided for @invalidAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant invalide'**
  String get invalidAmount;

  /// No description provided for @currentBalanceLabel.
  ///
  /// In fr, this message translates to:
  /// **'Solde actuel'**
  String get currentBalanceLabel;

  /// No description provided for @accountKindJoint.
  ///
  /// In fr, this message translates to:
  /// **'Joint'**
  String get accountKindJoint;

  /// No description provided for @accountKindSavings.
  ///
  /// In fr, this message translates to:
  /// **'Épargne'**
  String get accountKindSavings;

  /// No description provided for @accountNameRequired.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez un nom'**
  String get accountNameRequired;

  /// No description provided for @scheduledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Programmés · {account}'**
  String scheduledTitle(String account);

  /// No description provided for @scheduledAddButton.
  ///
  /// In fr, this message translates to:
  /// **'+ Ajouter un paiement programmé'**
  String get scheduledAddButton;

  /// No description provided for @scheduledKindBill.
  ///
  /// In fr, this message translates to:
  /// **'Prélèvement'**
  String get scheduledKindBill;

  /// No description provided for @scheduledKindIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenu'**
  String get scheduledKindIncome;

  /// No description provided for @scheduledKindTransfer.
  ///
  /// In fr, this message translates to:
  /// **'Virement programmé'**
  String get scheduledKindTransfer;

  /// No description provided for @scheduledKindSubscription.
  ///
  /// In fr, this message translates to:
  /// **'Abonnement'**
  String get scheduledKindSubscription;

  /// No description provided for @scheduledTypeFrequency.
  ///
  /// In fr, this message translates to:
  /// **'{type} · {frequency}'**
  String scheduledTypeFrequency(String type, String frequency);

  /// No description provided for @scheduledDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer ce paiement programmé ?'**
  String get scheduledDeleteTitle;

  /// No description provided for @scheduledDeleteMessage.
  ///
  /// In fr, this message translates to:
  /// **'Les opérations déjà créées sont conservées.'**
  String get scheduledDeleteMessage;

  /// No description provided for @deleteButton.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get deleteButton;

  /// No description provided for @scheduledFreqDaily.
  ///
  /// In fr, this message translates to:
  /// **'chaque jour'**
  String get scheduledFreqDaily;

  /// No description provided for @scheduledFreqWeekly.
  ///
  /// In fr, this message translates to:
  /// **'chaque semaine'**
  String get scheduledFreqWeekly;

  /// No description provided for @scheduledFreqBiweekly.
  ///
  /// In fr, this message translates to:
  /// **'toutes les 2 semaines'**
  String get scheduledFreqBiweekly;

  /// No description provided for @scheduledFreqMonthly.
  ///
  /// In fr, this message translates to:
  /// **'chaque mois'**
  String get scheduledFreqMonthly;

  /// No description provided for @scheduledFreqQuarterly.
  ///
  /// In fr, this message translates to:
  /// **'chaque trimestre'**
  String get scheduledFreqQuarterly;

  /// No description provided for @scheduledFreqSemiannual.
  ///
  /// In fr, this message translates to:
  /// **'chaque semestre'**
  String get scheduledFreqSemiannual;

  /// No description provided for @scheduledFreqYearly.
  ///
  /// In fr, this message translates to:
  /// **'chaque année'**
  String get scheduledFreqYearly;

  /// No description provided for @scheduledFreqEveryN.
  ///
  /// In fr, this message translates to:
  /// **'tous les {n} {unit}'**
  String scheduledFreqEveryN(int n, String unit);

  /// No description provided for @balanceTitle.
  ///
  /// In fr, this message translates to:
  /// **'Solde prévu · {account}'**
  String balanceTitle(String account);

  /// No description provided for @homeForecastDetail.
  ///
  /// In fr, this message translates to:
  /// **'30 jours · détail'**
  String get homeForecastDetail;

  /// No description provided for @balanceDays30.
  ///
  /// In fr, this message translates to:
  /// **'30 jours'**
  String get balanceDays30;

  /// No description provided for @balanceLegendBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde prévu'**
  String get balanceLegendBalance;

  /// No description provided for @balanceLegendIncome.
  ///
  /// In fr, this message translates to:
  /// **'Rentrée'**
  String get balanceLegendIncome;

  /// No description provided for @balanceLegendDebit.
  ///
  /// In fr, this message translates to:
  /// **'Prélèvement'**
  String get balanceLegendDebit;

  /// No description provided for @balanceLegendLow.
  ///
  /// In fr, this message translates to:
  /// **'Point bas'**
  String get balanceLegendLow;

  /// No description provided for @balanceAxisToday.
  ///
  /// In fr, this message translates to:
  /// **'auj.'**
  String get balanceAxisToday;

  /// No description provided for @balanceIn30.
  ///
  /// In fr, this message translates to:
  /// **'Dans 30 jours'**
  String get balanceIn30;

  /// No description provided for @balanceLow.
  ///
  /// In fr, this message translates to:
  /// **'Point bas · {date}'**
  String balanceLow(String date);

  /// No description provided for @balanceIncludeVariable.
  ///
  /// In fr, this message translates to:
  /// **'Inclure les dépenses variables estimées ({amount}/jour)'**
  String balanceIncludeVariable(String amount);

  /// No description provided for @habitSeen.
  ///
  /// In fr, this message translates to:
  /// **'Habitude annuelle · vue en {years}'**
  String habitSeen(String years);

  /// No description provided for @habitYearsAnd.
  ///
  /// In fr, this message translates to:
  /// **'{head} et {last}'**
  String habitYearsAnd(String head, String last);

  /// No description provided for @statsTabEvolution.
  ///
  /// In fr, this message translates to:
  /// **'Évolution'**
  String get statsTabEvolution;

  /// No description provided for @statsCumulativeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Cumul des dépenses'**
  String get statsCumulativeTitle;

  /// No description provided for @statsLegendThisMonth.
  ///
  /// In fr, this message translates to:
  /// **'Ce mois'**
  String get statsLegendThisMonth;

  /// No description provided for @statsLegendProjection.
  ///
  /// In fr, this message translates to:
  /// **'Projection'**
  String get statsLegendProjection;

  /// No description provided for @statsLegendAverage.
  ///
  /// In fr, this message translates to:
  /// **'Moy. 3 mois'**
  String get statsLegendAverage;

  /// No description provided for @statsLegendBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get statsLegendBudget;

  /// No description provided for @statsForecastPlanned.
  ///
  /// In fr, this message translates to:
  /// **'→ {amount} prévu'**
  String statsForecastPlanned(String amount);

  /// No description provided for @statsVsAverage.
  ///
  /// In fr, this message translates to:
  /// **'vs moyenne 3 mois'**
  String get statsVsAverage;

  /// No description provided for @statsVsMonth.
  ///
  /// In fr, this message translates to:
  /// **'vs {month}'**
  String statsVsMonth(String month);

  /// No description provided for @statsDailySubtitle.
  ///
  /// In fr, this message translates to:
  /// **'7 derniers jours'**
  String get statsDailySubtitle;

  /// No description provided for @statsVsPreviousMonth.
  ///
  /// In fr, this message translates to:
  /// **'{percent} vs {month}'**
  String statsVsPreviousMonth(String percent, String month);

  /// No description provided for @statsSeasonHabitsNote.
  ///
  /// In fr, this message translates to:
  /// **'Repérées automatiquement quand une dépense similaire revient à la même période deux années de suite. Activées, elles s\'ajoutent à la prévision du mois et au solde prévu des comptes. Supprimée, une habitude disparaît des listes et ne revient pas ; ses dépenses comptent alors comme dépenses variables.'**
  String get statsSeasonHabitsNote;

  /// No description provided for @statsSeasonNoHabits.
  ///
  /// In fr, this message translates to:
  /// **'Aucune habitude détectée pour l\'instant'**
  String get statsSeasonNoHabits;

  /// No description provided for @statsNextMonthForecast.
  ///
  /// In fr, this message translates to:
  /// **'{month} prévu'**
  String statsNextMonthForecast(String month);

  /// No description provided for @statsDailyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses par jour'**
  String get statsDailyTitle;

  /// No description provided for @statsDayBarLabel.
  ///
  /// In fr, this message translates to:
  /// **'{day} : {amount}'**
  String statsDayBarLabel(String day, String amount);

  /// No description provided for @statsTabCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get statsTabCategories;

  /// No description provided for @statsCategoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Répartition des dépenses'**
  String get statsCategoriesTitle;

  /// No description provided for @statsCategoriesSpent.
  ///
  /// In fr, this message translates to:
  /// **'dépensé'**
  String get statsCategoriesSpent;

  /// No description provided for @statsNoBudget.
  ///
  /// In fr, this message translates to:
  /// **'Pas de budget'**
  String get statsNoBudget;

  /// No description provided for @statsBudgetLeft.
  ///
  /// In fr, this message translates to:
  /// **'Budget {budget} · reste {left}'**
  String statsBudgetLeft(String budget, String left);

  /// No description provided for @statsTabSeason.
  ///
  /// In fr, this message translates to:
  /// **'Saison'**
  String get statsTabSeason;

  /// No description provided for @statsSeasonTitle.
  ///
  /// In fr, this message translates to:
  /// **'Saisonnalité · {years}'**
  String statsSeasonTitle(String years);

  /// No description provided for @statsSeasonHabitsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Habitudes annuelles détectées'**
  String get statsSeasonHabitsTitle;

  /// No description provided for @statsSeasonEstimate.
  ///
  /// In fr, this message translates to:
  /// **'~{amount}'**
  String statsSeasonEstimate(String amount);

  /// No description provided for @statsSeasonWindow.
  ///
  /// In fr, this message translates to:
  /// **'{start}–{end} {month}'**
  String statsSeasonWindow(String start, String end, String month);

  /// No description provided for @statsSeasonYear.
  ///
  /// In fr, this message translates to:
  /// **'{year} : {amount}'**
  String statsSeasonYear(String year, String amount);

  /// No description provided for @statsSeasonHabitToggle.
  ///
  /// In fr, this message translates to:
  /// **'Compter {habit} dans la prévision'**
  String statsSeasonHabitToggle(String habit);

  /// No description provided for @statsSeasonMoreHabits.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} autre habitude} other{{count} autres habitudes}}'**
  String statsSeasonMoreHabits(int count);

  /// No description provided for @statsTabTrend.
  ///
  /// In fr, this message translates to:
  /// **'Tendance'**
  String get statsTabTrend;

  /// No description provided for @statsTabSavings.
  ///
  /// In fr, this message translates to:
  /// **'Épargne'**
  String get statsTabSavings;

  /// No description provided for @statsFilterAccountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptes affichés'**
  String get statsFilterAccountsTitle;

  /// No description provided for @statsFilterSavingsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Épargne calculée sur'**
  String get statsFilterSavingsTitle;

  /// No description provided for @statsFilterAllSub.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes réunis'**
  String get statsFilterAllSub;

  /// No description provided for @statsFilterSavingsAllSub.
  ///
  /// In fr, this message translates to:
  /// **'Revenus − dépenses, quel que soit le compte'**
  String get statsFilterSavingsAllSub;

  /// No description provided for @statsFilterSavingsSavingsSub.
  ///
  /// In fr, this message translates to:
  /// **'Seulement ce qui a été versé sur vos comptes d\'épargne'**
  String get statsFilterSavingsSavingsSub;

  /// No description provided for @statsFilterBalance.
  ///
  /// In fr, this message translates to:
  /// **'Solde {amount}'**
  String statsFilterBalance(String amount);

  /// No description provided for @statsFilterSemantics.
  ///
  /// In fr, this message translates to:
  /// **'{title} : {choice}. Changer'**
  String statsFilterSemantics(String title, String choice);

  /// No description provided for @statsSavingsModeSavings.
  ///
  /// In fr, this message translates to:
  /// **'Comptes d\'épargne'**
  String get statsSavingsModeSavings;

  /// No description provided for @statsSavingsUnitMonth.
  ///
  /// In fr, this message translates to:
  /// **'Par mois'**
  String get statsSavingsUnitMonth;

  /// No description provided for @statsSavingsUnitYear.
  ///
  /// In fr, this message translates to:
  /// **'Par année'**
  String get statsSavingsUnitYear;

  /// No description provided for @statsSavingsTitleAll.
  ///
  /// In fr, this message translates to:
  /// **'Économies : revenus − dépenses'**
  String get statsSavingsTitleAll;

  /// No description provided for @statsSavingsTitleSavings.
  ///
  /// In fr, this message translates to:
  /// **'Versé sur l\'épargne'**
  String get statsSavingsTitleSavings;

  /// No description provided for @statsSavingsSubAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes · virements entre vos comptes exclus'**
  String get statsSavingsSubAll;

  /// No description provided for @statsSavingsSubSavings.
  ///
  /// In fr, this message translates to:
  /// **'Solde de {accounts} : versements − retraits + intérêts'**
  String statsSavingsSubSavings(String accounts);

  /// No description provided for @statsSavingsDetailMonthNow.
  ///
  /// In fr, this message translates to:
  /// **'{period} · en cours'**
  String statsSavingsDetailMonthNow(String period);

  /// No description provided for @statsSavingsDetailYearNow.
  ///
  /// In fr, this message translates to:
  /// **'{period} · jusqu\'à fin {month}'**
  String statsSavingsDetailYearNow(String period, String month);

  /// No description provided for @statsSavingsIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get statsSavingsIncome;

  /// No description provided for @statsSavingsExpenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get statsSavingsExpenses;

  /// No description provided for @statsSavingsSaved.
  ///
  /// In fr, this message translates to:
  /// **'Économies'**
  String get statsSavingsSaved;

  /// No description provided for @statsSavingsDeposits.
  ///
  /// In fr, this message translates to:
  /// **'Versements'**
  String get statsSavingsDeposits;

  /// No description provided for @statsSavingsWithdrawals.
  ///
  /// In fr, this message translates to:
  /// **'Retraits'**
  String get statsSavingsWithdrawals;

  /// No description provided for @statsSavingsInterest.
  ///
  /// In fr, this message translates to:
  /// **'Intérêts'**
  String get statsSavingsInterest;

  /// No description provided for @statsSavingsVariation.
  ///
  /// In fr, this message translates to:
  /// **'Variation'**
  String get statsSavingsVariation;

  /// No description provided for @statsSavingsTotalMonths.
  ///
  /// In fr, this message translates to:
  /// **'Total 12 mois'**
  String get statsSavingsTotalMonths;

  /// No description provided for @statsSavingsTotalSince.
  ///
  /// In fr, this message translates to:
  /// **'Total depuis {year}'**
  String statsSavingsTotalSince(String year);

  /// No description provided for @statsSavingsAverageMonth.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne par mois'**
  String get statsSavingsAverageMonth;

  /// No description provided for @statsSavingsAverageYear.
  ///
  /// In fr, this message translates to:
  /// **'Moyenne par an'**
  String get statsSavingsAverageYear;

  /// No description provided for @statsSavingsRateAll.
  ///
  /// In fr, this message translates to:
  /// **'Taux d\'épargne'**
  String get statsSavingsRateAll;

  /// No description provided for @statsSavingsRateSavings.
  ///
  /// In fr, this message translates to:
  /// **'Part des revenus'**
  String get statsSavingsRateSavings;

  /// No description provided for @statsSavingsLegendSetAside.
  ///
  /// In fr, this message translates to:
  /// **'Mis de côté'**
  String get statsSavingsLegendSetAside;

  /// No description provided for @statsSavingsLegendOverspent.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé plus que gagné'**
  String get statsSavingsLegendOverspent;

  /// No description provided for @statsSavingsLegendWithdrawn.
  ///
  /// In fr, this message translates to:
  /// **'Retiré'**
  String get statsSavingsLegendWithdrawn;

  /// No description provided for @statsSavingsLegendCurrent.
  ///
  /// In fr, this message translates to:
  /// **'En cours'**
  String get statsSavingsLegendCurrent;

  /// No description provided for @statsSavingsExplainTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment c\'est calculé ?'**
  String get statsSavingsExplainTitle;

  /// No description provided for @statsSavingsExplainAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes : tout ce qui reste à la fin de la période, quel que soit le compte. Une économie négative est un mois où vous avez dépensé plus que vos revenus.'**
  String get statsSavingsExplainAll;

  /// No description provided for @statsSavingsExplainSavings.
  ///
  /// In fr, this message translates to:
  /// **'Comptes d\'épargne : ce qui a vraiment été mis de côté. Choisissez le type Épargne d\'un compte depuis Comptes › Modifier.'**
  String get statsSavingsExplainSavings;

  /// No description provided for @statsSavingsEmptyTitle.
  ///
  /// In fr, this message translates to:
  /// **'Aucun compte d\'épargne'**
  String get statsSavingsEmptyTitle;

  /// No description provided for @statsSavingsEmptyBody.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le type Épargne pour votre livret ou votre compte épargne, pour voir ce que vous mettez de côté chaque mois.'**
  String get statsSavingsEmptyBody;

  /// No description provided for @statsSavingsOpenAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir Comptes'**
  String get statsSavingsOpenAccounts;

  /// No description provided for @statsSavingsBar.
  ///
  /// In fr, this message translates to:
  /// **'{period} : {value}'**
  String statsSavingsBar(String period, String value);

  /// No description provided for @statsTrendTitle.
  ///
  /// In fr, this message translates to:
  /// **'6 derniers mois'**
  String get statsTrendTitle;

  /// No description provided for @statsSeasonForecastMonths.
  ///
  /// In fr, this message translates to:
  /// **'Mois prévus'**
  String get statsSeasonForecastMonths;

  /// No description provided for @statsSeasonOtherMonths.
  ///
  /// In fr, this message translates to:
  /// **'Autres mois'**
  String get statsSeasonOtherMonths;

  /// No description provided for @statsSeasonAverageMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois moyen (×{value})'**
  String statsSeasonAverageMonth(String value);

  /// No description provided for @statsSeasonExplain.
  ///
  /// In fr, this message translates to:
  /// **'Coefficient = dépenses du mois par rapport à un mois moyen. Chiffres affichés pour les mois prévus et les écarts marqués.'**
  String get statsSeasonExplain;

  /// No description provided for @statsSeasonNoHistory.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore assez d\'historique pour calculer la saisonnalité.'**
  String get statsSeasonNoHistory;

  /// No description provided for @statsTrendRange.
  ///
  /// In fr, this message translates to:
  /// **'{start} → {end}'**
  String statsTrendRange(String start, String end);

  /// No description provided for @statsTrendActual.
  ///
  /// In fr, this message translates to:
  /// **'Réel'**
  String get statsTrendActual;

  /// No description provided for @statsTrendForecastUntil.
  ///
  /// In fr, this message translates to:
  /// **'Prévu d\'ici fin {month}'**
  String statsTrendForecastUntil(String month);

  /// No description provided for @statsTrendNoValue.
  ///
  /// In fr, this message translates to:
  /// **'—'**
  String get statsTrendNoValue;

  /// No description provided for @statsTrendNoHistory.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore assez d\'historique pour afficher la tendance.'**
  String get statsTrendNoHistory;

  /// No description provided for @statsTrendBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get statsTrendBudget;

  /// No description provided for @statsEvolutionHelp.
  ///
  /// In fr, this message translates to:
  /// **'Touchez le graphique pour lire un jour, une ligne de la légende pour isoler sa courbe.'**
  String get statsEvolutionHelp;

  /// No description provided for @statsEvolutionTipToday.
  ///
  /// In fr, this message translates to:
  /// **'{date} · aujourd\'hui'**
  String statsEvolutionTipToday(String date);

  /// No description provided for @statsEvolutionTipForecast.
  ///
  /// In fr, this message translates to:
  /// **'{date} · prévu'**
  String statsEvolutionTipForecast(String date);

  /// No description provided for @statsEvolutionSummary.
  ///
  /// In fr, this message translates to:
  /// **'Cumul des dépenses de {month} : {spent} au {day}, {forecast} prévus'**
  String statsEvolutionSummary(
    String month,
    String spent,
    int day,
    String forecast,
  );

  /// No description provided for @statsEvolutionSummaryAverage.
  ///
  /// In fr, this message translates to:
  /// **'moyenne 3 mois {amount}'**
  String statsEvolutionSummaryAverage(String amount);

  /// No description provided for @statsCategoriesTooltip.
  ///
  /// In fr, this message translates to:
  /// **'{category} · {amount} · {share} %'**
  String statsCategoriesTooltip(String category, String amount, String share);

  /// No description provided for @statsTrendForecastTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comment est calculée la prévision ?'**
  String get statsTrendForecastTitle;

  /// No description provided for @statsTrendForecastBody.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses déjà passées + moyenne journalière des dépenses variables (3 derniers mois) × jours restants × coefficient saisonnier du mois (mêmes mois des années précédentes) + habitudes annuelles détectées + prélèvements et virements programmés.'**
  String get statsTrendForecastBody;

  /// No description provided for @syncPillOpen.
  ///
  /// In fr, this message translates to:
  /// **'{count} à vérifier'**
  String syncPillOpen(int count);

  /// No description provided for @syncPillDone.
  ///
  /// In fr, this message translates to:
  /// **'Tout est à jour'**
  String get syncPillDone;

  /// No description provided for @syncHeaderTitle.
  ///
  /// In fr, this message translates to:
  /// **'Open banking · {count, plural, one{{count} compte} other{{count} comptes}}'**
  String syncHeaderTitle(int count);

  /// No description provided for @syncAutoLine.
  ///
  /// In fr, this message translates to:
  /// **'Auto chaque jour à 06:00 et au lancement si > 24 h · accès valide jusqu\'au {date}'**
  String syncAutoLine(String date);

  /// No description provided for @syncLastSyncToday.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro aujourd\'hui {time}'**
  String syncLastSyncToday(String time);

  /// No description provided for @syncLastSyncOn.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro {date} {time}'**
  String syncLastSyncOn(String date, String time);

  /// No description provided for @syncNever.
  ///
  /// In fr, this message translates to:
  /// **'Jamais synchronisé'**
  String get syncNever;

  /// No description provided for @syncCounterAuto.
  ///
  /// In fr, this message translates to:
  /// **'Rapprochées auto'**
  String get syncCounterAuto;

  /// No description provided for @syncCounterRules.
  ///
  /// In fr, this message translates to:
  /// **'Règles'**
  String get syncCounterRules;

  /// No description provided for @syncNow.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser maintenant'**
  String get syncNow;

  /// No description provided for @syncRunning.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation…'**
  String get syncRunning;

  /// No description provided for @syncBank.
  ///
  /// In fr, this message translates to:
  /// **'BANQUE'**
  String get syncBank;

  /// No description provided for @syncEntry.
  ///
  /// In fr, this message translates to:
  /// **'SAISIE'**
  String get syncEntry;

  /// No description provided for @syncRulesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Règles apprises'**
  String get syncRulesTitle;

  /// No description provided for @syncRulesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune règle pour l\'instant'**
  String get syncRulesEmpty;

  /// No description provided for @settingsDataTitle.
  ///
  /// In fr, this message translates to:
  /// **'Données'**
  String get settingsDataTitle;

  /// No description provided for @settingsExportBackup.
  ///
  /// In fr, this message translates to:
  /// **'Exporter une sauvegarde'**
  String get settingsExportBackup;

  /// No description provided for @settingsRestoreBackup.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer une sauvegarde'**
  String get settingsRestoreBackup;

  /// No description provided for @settingsImportSpreadsheet.
  ///
  /// In fr, this message translates to:
  /// **'Importer depuis une autre app'**
  String get settingsImportSpreadsheet;

  /// No description provided for @backupExportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Exporter une sauvegarde'**
  String get backupExportTitle;

  /// No description provided for @backupCountAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get backupCountAccounts;

  /// No description provided for @backupCountCategories.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get backupCountCategories;

  /// No description provided for @backupCountTransactions.
  ///
  /// In fr, this message translates to:
  /// **'Opérations'**
  String get backupCountTransactions;

  /// No description provided for @backupCountScheduled.
  ///
  /// In fr, this message translates to:
  /// **'Paiements programmés'**
  String get backupCountScheduled;

  /// No description provided for @backupCountRules.
  ///
  /// In fr, this message translates to:
  /// **'Règles apprises'**
  String get backupCountRules;

  /// No description provided for @backupNoSecrets.
  ///
  /// In fr, this message translates to:
  /// **'Sans les secrets bancaires'**
  String get backupNoSecrets;

  /// No description provided for @backupSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le fichier'**
  String get backupSave;

  /// No description provided for @backupSaved.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde enregistrée'**
  String get backupSaved;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer une sauvegarde'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreExportedAt.
  ///
  /// In fr, this message translates to:
  /// **'Exportée le {date}'**
  String backupRestoreExportedAt(String date);

  /// No description provided for @backupRestoreWarning.
  ///
  /// In fr, this message translates to:
  /// **'Remplace les données actuelles ({count, plural, one{{count} opération} other{{count} opérations}})'**
  String backupRestoreWarning(int count);

  /// No description provided for @backupRestoreAction.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get backupRestoreAction;

  /// No description provided for @backupRestored.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde restaurée'**
  String get backupRestored;

  /// No description provided for @backupRestoreUnreadable.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'a pas pu être lu'**
  String get backupRestoreUnreadable;

  /// No description provided for @backupErrorNotABackup.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n\'est pas une sauvegarde'**
  String get backupErrorNotABackup;

  /// No description provided for @backupErrorUnreadable.
  ///
  /// In fr, this message translates to:
  /// **'Version de sauvegarde illisible'**
  String get backupErrorUnreadable;

  /// No description provided for @backupErrorNewer.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde d\'une version plus récente de l\'app'**
  String get backupErrorNewer;

  /// No description provided for @backupErrorInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : « {field} » incorrect dans {section}'**
  String backupErrorInvalid(String field, String section);

  /// No description provided for @backupErrorDup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : identifiant « {id} » en double dans {section}'**
  String backupErrorDup(String id, String section);

  /// No description provided for @backupErrorMissingAccount.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : le compte « {id} » est introuvable'**
  String backupErrorMissingAccount(String id);

  /// No description provided for @backupErrorMissingCategory.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : la catégorie « {id} » est introuvable'**
  String backupErrorMissingCategory(String id);

  /// No description provided for @backupErrorTransfer.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : le virement « {id} » est incomplet'**
  String backupErrorTransfer(String id);

  /// No description provided for @backupErrorDate.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde invalide : date « {value} » incorrecte'**
  String backupErrorDate(String value);

  /// No description provided for @sourceImported.
  ///
  /// In fr, this message translates to:
  /// **'Importé'**
  String get sourceImported;

  /// No description provided for @sourceAdjustment.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement'**
  String get sourceAdjustment;

  /// No description provided for @importTitle.
  ///
  /// In fr, this message translates to:
  /// **'Importer depuis une autre app'**
  String get importTitle;

  /// No description provided for @importSummary.
  ///
  /// In fr, this message translates to:
  /// **'{expenses, plural, =1{1 dépense} other{{expenses} dépenses}} · {incomes, plural, =1{1 revenu} other{{incomes} revenus}} · {transfers, plural, =1{1 virement} other{{transfers} virements}}'**
  String importSummary(int expenses, int incomes, int transfers);

  /// No description provided for @importPeriod.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {to}'**
  String importPeriod(String from, String to);

  /// No description provided for @importAccountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get importAccountsTitle;

  /// No description provided for @importCategoriesTitle.
  ///
  /// In fr, this message translates to:
  /// **'Catégories'**
  String get importCategoriesTitle;

  /// No description provided for @importNewAccount.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get importNewAccount;

  /// No description provided for @importNewCategory.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle catégorie'**
  String get importNewCategory;

  /// No description provided for @importSkipEntered.
  ///
  /// In fr, this message translates to:
  /// **'Ignorer les opérations déjà saisies ({count})'**
  String importSkipEntered(int count);

  /// No description provided for @importRejected.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 ligne rejetée} other{{count} lignes rejetées}}'**
  String importRejected(int count);

  /// No description provided for @importReasonDate.
  ///
  /// In fr, this message translates to:
  /// **'date invalide'**
  String get importReasonDate;

  /// No description provided for @importReasonAmount.
  ///
  /// In fr, this message translates to:
  /// **'montant invalide'**
  String get importReasonAmount;

  /// No description provided for @importReasonPositive.
  ///
  /// In fr, this message translates to:
  /// **'le montant doit être positif'**
  String get importReasonPositive;

  /// No description provided for @importReasonMissing.
  ///
  /// In fr, this message translates to:
  /// **'{field} manquant'**
  String importReasonMissing(String field);

  /// No description provided for @importReasonCurrency.
  ///
  /// In fr, this message translates to:
  /// **'devise non prise en charge ({currency})'**
  String importReasonCurrency(String currency);

  /// No description provided for @importAction.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =0{0 opération à importer} =1{Importer 1 opération} other{Importer {count} opérations}}'**
  String importAction(int count);

  /// No description provided for @importDone.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 opération importée} other{{count} opérations importées}}'**
  String importDone(int count);

  /// No description provided for @importUnreadable.
  ///
  /// In fr, this message translates to:
  /// **'Fichier non reconnu'**
  String get importUnreadable;

  /// No description provided for @importScheduled.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 paiement régulier} other{{count} paiements réguliers}}'**
  String importScheduled(int count);

  /// No description provided for @importUncategorized.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 opération sans catégorie} other{{count} opérations sans catégorie}}'**
  String importUncategorized(int count);

  /// No description provided for @importAlreadyImported.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 déjà importée} other{{count} déjà importées}}'**
  String importAlreadyImported(int count);

  /// No description provided for @importBalanceGap.
  ///
  /// In fr, this message translates to:
  /// **'Ancienne app : {legacy} · ici après l\'import : {after}'**
  String importBalanceGap(String legacy, String after);

  /// No description provided for @importAdjustOpening.
  ///
  /// In fr, this message translates to:
  /// **'Ajuster le solde d\'ouverture'**
  String get importAdjustOpening;

  /// No description provided for @importIncludeDisabled.
  ///
  /// In fr, this message translates to:
  /// **'Importer les paiements désactivés'**
  String get importIncludeDisabled;

  /// No description provided for @categoryGroup_quotidien.
  ///
  /// In fr, this message translates to:
  /// **'Quotidien'**
  String get categoryGroup_quotidien;

  /// No description provided for @categoryIcon_cafe.
  ///
  /// In fr, this message translates to:
  /// **'Café'**
  String get categoryIcon_cafe;

  /// No description provided for @categoryIcon_bar.
  ///
  /// In fr, this message translates to:
  /// **'Bar'**
  String get categoryIcon_bar;

  /// No description provided for @categoryIcon_boulangerie.
  ///
  /// In fr, this message translates to:
  /// **'Boulangerie'**
  String get categoryIcon_boulangerie;

  /// No description provided for @categoryIcon_tabac.
  ///
  /// In fr, this message translates to:
  /// **'Tabac'**
  String get categoryIcon_tabac;

  /// No description provided for @categoryGroup_maison.
  ///
  /// In fr, this message translates to:
  /// **'Maison'**
  String get categoryGroup_maison;

  /// No description provided for @categoryIcon_loyer.
  ///
  /// In fr, this message translates to:
  /// **'Loyer'**
  String get categoryIcon_loyer;

  /// No description provided for @categoryIcon_eau.
  ///
  /// In fr, this message translates to:
  /// **'Eau'**
  String get categoryIcon_eau;

  /// No description provided for @categoryIcon_internet.
  ///
  /// In fr, this message translates to:
  /// **'Internet'**
  String get categoryIcon_internet;

  /// No description provided for @categoryIcon_telephone.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone'**
  String get categoryIcon_telephone;

  /// No description provided for @categoryIcon_meubles.
  ///
  /// In fr, this message translates to:
  /// **'Meubles'**
  String get categoryIcon_meubles;

  /// No description provided for @categoryIcon_bricolage.
  ///
  /// In fr, this message translates to:
  /// **'Bricolage'**
  String get categoryIcon_bricolage;

  /// No description provided for @categoryIcon_jardin.
  ///
  /// In fr, this message translates to:
  /// **'Jardin'**
  String get categoryIcon_jardin;

  /// No description provided for @categoryIcon_menage.
  ///
  /// In fr, this message translates to:
  /// **'Ménage'**
  String get categoryIcon_menage;

  /// No description provided for @categoryGroup_transport.
  ///
  /// In fr, this message translates to:
  /// **'Transport'**
  String get categoryGroup_transport;

  /// No description provided for @categoryIcon_voiture.
  ///
  /// In fr, this message translates to:
  /// **'Voiture'**
  String get categoryIcon_voiture;

  /// No description provided for @categoryIcon_carburant.
  ///
  /// In fr, this message translates to:
  /// **'Carburant'**
  String get categoryIcon_carburant;

  /// No description provided for @categoryIcon_parking.
  ///
  /// In fr, this message translates to:
  /// **'Parking'**
  String get categoryIcon_parking;

  /// No description provided for @categoryIcon_train.
  ///
  /// In fr, this message translates to:
  /// **'Train'**
  String get categoryIcon_train;

  /// No description provided for @categoryIcon_bus.
  ///
  /// In fr, this message translates to:
  /// **'Bus'**
  String get categoryIcon_bus;

  /// No description provided for @categoryIcon_velo.
  ///
  /// In fr, this message translates to:
  /// **'Vélo'**
  String get categoryIcon_velo;

  /// No description provided for @categoryIcon_avion.
  ///
  /// In fr, this message translates to:
  /// **'Avion'**
  String get categoryIcon_avion;

  /// No description provided for @categoryIcon_taxi.
  ///
  /// In fr, this message translates to:
  /// **'Taxi'**
  String get categoryIcon_taxi;

  /// No description provided for @categoryGroup_sante.
  ///
  /// In fr, this message translates to:
  /// **'Santé et soin'**
  String get categoryGroup_sante;

  /// No description provided for @categoryIcon_sante.
  ///
  /// In fr, this message translates to:
  /// **'Santé'**
  String get categoryIcon_sante;

  /// No description provided for @categoryIcon_pharmacie.
  ///
  /// In fr, this message translates to:
  /// **'Pharmacie'**
  String get categoryIcon_pharmacie;

  /// No description provided for @categoryIcon_sport.
  ///
  /// In fr, this message translates to:
  /// **'Sport'**
  String get categoryIcon_sport;

  /// No description provided for @categoryIcon_beaute.
  ///
  /// In fr, this message translates to:
  /// **'Beauté'**
  String get categoryIcon_beaute;

  /// No description provided for @categoryIcon_coiffeur.
  ///
  /// In fr, this message translates to:
  /// **'Coiffeur'**
  String get categoryIcon_coiffeur;

  /// No description provided for @categoryGroup_loisirs.
  ///
  /// In fr, this message translates to:
  /// **'Loisirs'**
  String get categoryGroup_loisirs;

  /// No description provided for @categoryIcon_cinema.
  ///
  /// In fr, this message translates to:
  /// **'Cinéma'**
  String get categoryIcon_cinema;

  /// No description provided for @categoryIcon_musique.
  ///
  /// In fr, this message translates to:
  /// **'Musique'**
  String get categoryIcon_musique;

  /// No description provided for @categoryIcon_jeux.
  ///
  /// In fr, this message translates to:
  /// **'Jeux'**
  String get categoryIcon_jeux;

  /// No description provided for @categoryIcon_livres.
  ///
  /// In fr, this message translates to:
  /// **'Livres'**
  String get categoryIcon_livres;

  /// No description provided for @categoryIcon_sorties.
  ///
  /// In fr, this message translates to:
  /// **'Sorties'**
  String get categoryIcon_sorties;

  /// No description provided for @categoryGroup_famille.
  ///
  /// In fr, this message translates to:
  /// **'Famille et proches'**
  String get categoryGroup_famille;

  /// No description provided for @categoryIcon_famille.
  ///
  /// In fr, this message translates to:
  /// **'Famille'**
  String get categoryIcon_famille;

  /// No description provided for @categoryIcon_enfants.
  ///
  /// In fr, this message translates to:
  /// **'Enfants'**
  String get categoryIcon_enfants;

  /// No description provided for @categoryIcon_bebe.
  ///
  /// In fr, this message translates to:
  /// **'Bébé'**
  String get categoryIcon_bebe;

  /// No description provided for @categoryIcon_animaux.
  ///
  /// In fr, this message translates to:
  /// **'Animaux'**
  String get categoryIcon_animaux;

  /// No description provided for @categoryIcon_amis.
  ///
  /// In fr, this message translates to:
  /// **'Amis'**
  String get categoryIcon_amis;

  /// No description provided for @categoryIcon_anniversaire.
  ///
  /// In fr, this message translates to:
  /// **'Anniversaire'**
  String get categoryIcon_anniversaire;

  /// No description provided for @categoryGroup_argent.
  ///
  /// In fr, this message translates to:
  /// **'Argent'**
  String get categoryGroup_argent;

  /// No description provided for @categoryIcon_salaire.
  ///
  /// In fr, this message translates to:
  /// **'Salaire'**
  String get categoryIcon_salaire;

  /// No description provided for @categoryIcon_banque.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get categoryIcon_banque;

  /// No description provided for @categoryIcon_epargne.
  ///
  /// In fr, this message translates to:
  /// **'Épargne'**
  String get categoryIcon_epargne;

  /// No description provided for @categoryIcon_investissement.
  ///
  /// In fr, this message translates to:
  /// **'Investissement'**
  String get categoryIcon_investissement;

  /// No description provided for @categoryIcon_impots.
  ///
  /// In fr, this message translates to:
  /// **'Impôts'**
  String get categoryIcon_impots;

  /// No description provided for @categoryIcon_assurance.
  ///
  /// In fr, this message translates to:
  /// **'Assurance'**
  String get categoryIcon_assurance;

  /// No description provided for @categoryIcon_remboursement.
  ///
  /// In fr, this message translates to:
  /// **'Remboursement'**
  String get categoryIcon_remboursement;

  /// No description provided for @categoryIcon_dons.
  ///
  /// In fr, this message translates to:
  /// **'Dons'**
  String get categoryIcon_dons;

  /// No description provided for @categoryIcon_abonnements.
  ///
  /// In fr, this message translates to:
  /// **'Abonnements'**
  String get categoryIcon_abonnements;

  /// No description provided for @categoryIcon_frais.
  ///
  /// In fr, this message translates to:
  /// **'Frais'**
  String get categoryIcon_frais;

  /// No description provided for @categoryGroup_divers.
  ///
  /// In fr, this message translates to:
  /// **'Divers'**
  String get categoryGroup_divers;

  /// No description provided for @categoryIcon_electronique.
  ///
  /// In fr, this message translates to:
  /// **'Électronique'**
  String get categoryIcon_electronique;

  /// No description provided for @categoryIcon_autre.
  ///
  /// In fr, this message translates to:
  /// **'Autre'**
  String get categoryIcon_autre;

  /// No description provided for @operationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Opérations'**
  String get operationsTitle;

  /// No description provided for @operationsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération'**
  String get operationsEmpty;

  /// No description provided for @operationsSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une opération'**
  String get operationsSearchHint;

  /// No description provided for @operationsTypeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout'**
  String get operationsTypeAll;

  /// No description provided for @operationsTypeExpenses.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses'**
  String get operationsTypeExpenses;

  /// No description provided for @operationsTypeIncome.
  ///
  /// In fr, this message translates to:
  /// **'Revenus'**
  String get operationsTypeIncome;

  /// No description provided for @operationsTypeTransfers.
  ///
  /// In fr, this message translates to:
  /// **'Virements'**
  String get operationsTypeTransfers;

  /// No description provided for @operationsTotalLabel.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses affichées'**
  String get operationsTotalLabel;

  /// No description provided for @deleteBankWarning.
  ///
  /// In fr, this message translates to:
  /// **'Cette opération figure sur votre relevé bancaire. Elle ne sera pas recréée par la synchro et le solde du compte sera décalé.'**
  String get deleteBankWarning;

  /// No description provided for @bankLinkedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Liée à la banque'**
  String get bankLinkedTitle;

  /// No description provided for @bankStatusPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente de la banque'**
  String get bankStatusPending;

  /// No description provided for @bankStatusAbsent.
  ///
  /// In fr, this message translates to:
  /// **'Introuvable à la banque'**
  String get bankStatusAbsent;

  /// No description provided for @operationsLegend.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une opération pour la modifier, balayez-la vers la gauche pour la supprimer. À droite : chaîne = liée à la banque, horloge = en attente de la banque (5 jours ou moins), chaîne brisée rouge = introuvable à la banque.'**
  String get operationsLegend;

  /// No description provided for @bankCardSubtitleBank.
  ///
  /// In fr, this message translates to:
  /// **'Créée depuis le relevé bancaire'**
  String get bankCardSubtitleBank;

  /// No description provided for @bankCardSubtitleMatched.
  ///
  /// In fr, this message translates to:
  /// **'Votre saisie est liée à cette transaction'**
  String get bankCardSubtitleMatched;

  /// No description provided for @bankCardBlock.
  ///
  /// In fr, this message translates to:
  /// **'Banque'**
  String get bankCardBlock;

  /// No description provided for @bankCardBooked.
  ///
  /// In fr, this message translates to:
  /// **'Passée à la banque {date}'**
  String bankCardBooked(String date);

  /// No description provided for @bankCardDelay.
  ///
  /// In fr, this message translates to:
  /// **'({days} j)'**
  String bankCardDelay(String days);

  /// No description provided for @bankCardRef.
  ///
  /// In fr, this message translates to:
  /// **'Réf. {reference}'**
  String bankCardRef(String reference);

  /// No description provided for @bankCardNote.
  ///
  /// In fr, this message translates to:
  /// **'Le montant vient du relevé : la banque fait foi. La date reste la vôtre, la banque passe souvent les opérations avec retard.'**
  String get bankCardNote;

  /// No description provided for @editAnywayButton.
  ///
  /// In fr, this message translates to:
  /// **'Modifier quand même'**
  String get editAnywayButton;

  /// No description provided for @editAnywayTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier une opération validée ?'**
  String get editAnywayTitle;

  /// No description provided for @editAnywayBody.
  ///
  /// In fr, this message translates to:
  /// **'Cette opération figure sur votre relevé bancaire. Si vous changez le montant, le solde du compte sera décalé par rapport à la banque.'**
  String get editAnywayBody;

  /// No description provided for @operationsSeeAll.
  ///
  /// In fr, this message translates to:
  /// **'Voir tout'**
  String get operationsSeeAll;

  /// No description provided for @scheduledSeeAll.
  ///
  /// In fr, this message translates to:
  /// **'Tout voir'**
  String get scheduledSeeAll;

  /// No description provided for @scheduledGroupActive.
  ///
  /// In fr, this message translates to:
  /// **'Actifs'**
  String get scheduledGroupActive;

  /// No description provided for @scheduledGroupPaused.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get scheduledGroupPaused;

  /// No description provided for @scheduledGroupEnded.
  ///
  /// In fr, this message translates to:
  /// **'Terminés'**
  String get scheduledGroupEnded;

  /// No description provided for @scheduledAllAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Tous'**
  String get scheduledAllAccounts;

  /// No description provided for @editScheduledTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier le paiement programmé'**
  String get editScheduledTitle;

  /// No description provided for @scheduledSwitchTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Mettre en pause'**
  String get scheduledSwitchTooltip;

  /// No description provided for @scheduledListTitle.
  ///
  /// In fr, this message translates to:
  /// **'Paiements programmés'**
  String get scheduledListTitle;

  /// No description provided for @scheduledFreqOnce.
  ///
  /// In fr, this message translates to:
  /// **'une fois'**
  String get scheduledFreqOnce;

  /// No description provided for @scheduleButton.
  ///
  /// In fr, this message translates to:
  /// **'Programmer'**
  String get scheduleButton;

  /// No description provided for @dateTomorrow.
  ///
  /// In fr, this message translates to:
  /// **'Demain'**
  String get dateTomorrow;

  /// No description provided for @scheduledSaved.
  ///
  /// In fr, this message translates to:
  /// **'Programmé pour le {date}'**
  String scheduledSaved(String date);

  /// No description provided for @operationsUpcoming.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{1 opération à venir} other{{count} opérations à venir}}'**
  String operationsUpcoming(int count);

  /// No description provided for @habitDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'habitude'**
  String get habitDelete;

  /// No description provided for @habitDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette habitude ?'**
  String get habitDeleteTitle;

  /// No description provided for @habitDeleted.
  ///
  /// In fr, this message translates to:
  /// **'Habitude supprimée'**
  String get habitDeleted;

  /// No description provided for @habitDeletedCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} habitude supprimée} other{{count} habitudes supprimées}}'**
  String habitDeletedCount(int count);

  /// No description provided for @habitRestore.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get habitRestore;

  /// No description provided for @habitDeletedSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Habitudes supprimées'**
  String get habitDeletedSheetTitle;

  /// No description provided for @habitUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get habitUndo;

  /// No description provided for @settingsAccountsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Comptes et budget'**
  String get settingsAccountsTitle;

  /// No description provided for @settingsDefaultAccount.
  ///
  /// In fr, this message translates to:
  /// **'Compte par défaut'**
  String get settingsDefaultAccount;

  /// No description provided for @settingsHomeFilter.
  ///
  /// In fr, this message translates to:
  /// **'Accueil ouvert sur'**
  String get settingsHomeFilter;

  /// No description provided for @settingsHomeFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Tous les comptes'**
  String get settingsHomeFilterAll;

  /// No description provided for @settingsHomeFilterDefault.
  ///
  /// In fr, this message translates to:
  /// **'Compte par défaut'**
  String get settingsHomeFilterDefault;

  /// No description provided for @budgetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Budget mensuel'**
  String get budgetTitle;

  /// No description provided for @budgetOpenTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la répartition du budget'**
  String get budgetOpenTooltip;

  /// No description provided for @settingsBudget.
  ///
  /// In fr, this message translates to:
  /// **'Budget mensuel'**
  String get settingsBudget;

  /// No description provided for @settingsBudgetSummary.
  ///
  /// In fr, this message translates to:
  /// **'{total} / mois · {status}'**
  String settingsBudgetSummary(String total, String status);

  /// No description provided for @accountsBudgetButton.
  ///
  /// In fr, this message translates to:
  /// **'Budget'**
  String get accountsBudgetButton;

  /// No description provided for @budgetAccountsTotalLabel.
  ///
  /// In fr, this message translates to:
  /// **'Budget des comptes'**
  String get budgetAccountsTotalLabel;

  /// No description provided for @budgetUnallocated.
  ///
  /// In fr, this message translates to:
  /// **'{amount} non répartis'**
  String budgetUnallocated(String amount);

  /// No description provided for @budgetBalanced.
  ///
  /// In fr, this message translates to:
  /// **'Réparti'**
  String get budgetBalanced;

  /// No description provided for @budgetOver.
  ///
  /// In fr, this message translates to:
  /// **'Dépassement de {amount}'**
  String budgetOver(String amount);

  /// No description provided for @budgetCategoriesLine.
  ///
  /// In fr, this message translates to:
  /// **'Catégories {amount}'**
  String budgetCategoriesLine(String amount);

  /// No description provided for @budgetRestLine.
  ///
  /// In fr, this message translates to:
  /// **'Non réparti {amount}'**
  String budgetRestLine(String amount);

  /// No description provided for @budgetBeyondLine.
  ///
  /// In fr, this message translates to:
  /// **'Au-delà {amount}'**
  String budgetBeyondLine(String amount);

  /// No description provided for @budgetSpentThisMonth.
  ///
  /// In fr, this message translates to:
  /// **'dépensé ce mois {amount}'**
  String budgetSpentThisMonth(String amount);

  /// No description provided for @budgetNoBudget.
  ///
  /// In fr, this message translates to:
  /// **'Sans budget'**
  String get budgetNoBudget;

  /// No description provided for @budgetNoBudgetSpent.
  ///
  /// In fr, this message translates to:
  /// **'Sans budget · dépensé {amount}'**
  String budgetNoBudgetSpent(String amount);

  /// No description provided for @budgetShareSpent.
  ///
  /// In fr, this message translates to:
  /// **'{share} % du total · dépensé {spent}'**
  String budgetShareSpent(int share, String spent);

  /// No description provided for @budgetNote.
  ///
  /// In fr, this message translates to:
  /// **'Les catégories sont communes à tous les comptes : leur total se compare à la somme des budgets des comptes. Un dépassement est signalé, pas bloqué.'**
  String get budgetNote;

  /// No description provided for @budgetDecTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Moins {amount}'**
  String budgetDecTooltip(String amount);

  /// No description provided for @budgetIncTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Plus {amount}'**
  String budgetIncTooltip(String amount);

  /// No description provided for @budgetAccountsSection.
  ///
  /// In fr, this message translates to:
  /// **'Comptes'**
  String get budgetAccountsSection;

  /// No description provided for @budgetCategoriesSection.
  ///
  /// In fr, this message translates to:
  /// **'Catégories de dépense'**
  String get budgetCategoriesSection;

  /// No description provided for @budgetWithoutBudget.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} catégorie sans budget} other{{count} catégories sans budget}}'**
  String budgetWithoutBudget(int count);

  /// No description provided for @daySpendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses du jour'**
  String get daySpendingTitle;

  /// No description provided for @weekSpendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses de la semaine'**
  String get weekSpendingTitle;

  /// No description provided for @yearSpendingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses de l\'année'**
  String get yearSpendingTitle;

  /// No description provided for @remainingOnAccounts.
  ///
  /// In fr, this message translates to:
  /// **'Reste sur les comptes'**
  String get remainingOnAccounts;

  /// No description provided for @remainingOnAccount.
  ///
  /// In fr, this message translates to:
  /// **'Reste sur le {name}'**
  String remainingOnAccount(String name);

  /// No description provided for @spentInDay.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé ce jour'**
  String get spentInDay;

  /// No description provided for @spentInWeek.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé sur la semaine'**
  String get spentInWeek;

  /// No description provided for @spentInYear.
  ///
  /// In fr, this message translates to:
  /// **'Dépensé sur l\'année'**
  String get spentInYear;

  /// No description provided for @periodUnitDay.
  ///
  /// In fr, this message translates to:
  /// **'Jour'**
  String get periodUnitDay;

  /// No description provided for @periodUnitWeek.
  ///
  /// In fr, this message translates to:
  /// **'Semaine'**
  String get periodUnitWeek;

  /// No description provided for @periodUnitMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois'**
  String get periodUnitMonth;

  /// No description provided for @periodUnitYear.
  ///
  /// In fr, this message translates to:
  /// **'Année'**
  String get periodUnitYear;

  /// No description provided for @periodBackToToday.
  ///
  /// In fr, this message translates to:
  /// **'Revenir à aujourd\'hui'**
  String get periodBackToToday;

  /// No description provided for @periodSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Période affichée'**
  String get periodSheetTitle;

  /// No description provided for @periodCurrentSub.
  ///
  /// In fr, this message translates to:
  /// **'Mois en cours · prévision'**
  String get periodCurrentSub;

  /// No description provided for @periodPastSub.
  ///
  /// In fr, this message translates to:
  /// **'Réel'**
  String get periodPastSub;

  /// No description provided for @periodNote.
  ///
  /// In fr, this message translates to:
  /// **'Budget de la période au prorata du budget mensuel. La prévision n\'existe que pour le mois en cours.'**
  String get periodNote;

  /// No description provided for @settingsBankConfigured.
  ///
  /// In fr, this message translates to:
  /// **'Accès configuré'**
  String get settingsBankConfigured;

  /// No description provided for @settingsBankKeyInvalidated.
  ///
  /// In fr, this message translates to:
  /// **'Clé à régénérer'**
  String get settingsBankKeyInvalidated;

  /// No description provided for @settingsBankConfigure.
  ///
  /// In fr, this message translates to:
  /// **'Configurer'**
  String get settingsBankConfigure;

  /// No description provided for @settingsBankRegenerate.
  ///
  /// In fr, this message translates to:
  /// **'Régénérer la clé'**
  String get settingsBankRegenerate;

  /// No description provided for @bankConfigureTitle.
  ///
  /// In fr, this message translates to:
  /// **'Configurer l\'accès bancaire'**
  String get bankConfigureTitle;

  /// No description provided for @bankStepGenerate.
  ///
  /// In fr, this message translates to:
  /// **'1. Générer ou importer la clé'**
  String get bankStepGenerate;

  /// No description provided for @bankGenerateButton.
  ///
  /// In fr, this message translates to:
  /// **'Générer et sauvegarder'**
  String get bankGenerateButton;

  /// No description provided for @bankKeyGenerated.
  ///
  /// In fr, this message translates to:
  /// **'Clé générée'**
  String get bankKeyGenerated;

  /// No description provided for @bankImportButton.
  ///
  /// In fr, this message translates to:
  /// **'Importer une clé'**
  String get bankImportButton;

  /// No description provided for @bankKeyHelp.
  ///
  /// In fr, this message translates to:
  /// **'La clé est créée dans l\'app, sauvegardée dans un fichier chiffré par une phrase de passe, puis placée dans le Keystore du téléphone. Vous pouvez aussi importer une sauvegarde ou une clé PEM.'**
  String get bankKeyHelp;

  /// No description provided for @bankPassphraseLabel.
  ///
  /// In fr, this message translates to:
  /// **'Phrase de passe'**
  String get bankPassphraseLabel;

  /// No description provided for @bankPassphraseConfirmLabel.
  ///
  /// In fr, this message translates to:
  /// **'Confirmer la phrase de passe'**
  String get bankPassphraseConfirmLabel;

  /// No description provided for @bankPassphraseSubmit.
  ///
  /// In fr, this message translates to:
  /// **'Valider'**
  String get bankPassphraseSubmit;

  /// No description provided for @bankPassphraseError.
  ///
  /// In fr, this message translates to:
  /// **'12 caractères minimum, identiques dans les deux champs.'**
  String get bankPassphraseError;

  /// No description provided for @bankPassphraseCreateHelp.
  ///
  /// In fr, this message translates to:
  /// **'Elle chiffre le fichier de sauvegarde. Quiconque a le fichier et la phrase de passe peut signer : gardez-les séparés.'**
  String get bankPassphraseCreateHelp;

  /// No description provided for @bankPassphraseOpenHelp.
  ///
  /// In fr, this message translates to:
  /// **'Saisissez la phrase de passe de cette sauvegarde.'**
  String get bankPassphraseOpenHelp;

  /// No description provided for @bankGenerateError.
  ///
  /// In fr, this message translates to:
  /// **'La clé n\'a pas pu être créée ou enregistrée. Rien n\'a été importé.'**
  String get bankGenerateError;

  /// No description provided for @bankImportError.
  ///
  /// In fr, this message translates to:
  /// **'Import impossible : phrase de passe fausse ou fichier qui n\'est pas une clé RSA.'**
  String get bankImportError;

  /// No description provided for @bankStepShare.
  ///
  /// In fr, this message translates to:
  /// **'2. Partager le certificat'**
  String get bankStepShare;

  /// No description provided for @bankShareHelp.
  ///
  /// In fr, this message translates to:
  /// **'Dans le control panel d\'Enable Banking : créez une application, choisissez de fournir votre propre clé publique, importez le certificat partagé, validez par « Register », puis copiez l\'id de l\'application.'**
  String get bankShareHelp;

  /// No description provided for @bankShareButton.
  ///
  /// In fr, this message translates to:
  /// **'Partager le certificat'**
  String get bankShareButton;

  /// No description provided for @bankStepAppId.
  ///
  /// In fr, this message translates to:
  /// **'3. Saisir l\'id d\'application'**
  String get bankStepAppId;

  /// No description provided for @bankAppIdLabel.
  ///
  /// In fr, this message translates to:
  /// **'Id d\'application'**
  String get bankAppIdLabel;

  /// No description provided for @bankAppIdInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Id invalide : un UUID est attendu.'**
  String get bankAppIdInvalid;

  /// No description provided for @bankSaveButton.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get bankSaveButton;

  /// No description provided for @bankRegenerateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Régénérer la clé ?'**
  String get bankRegenerateTitle;

  /// No description provided for @bankRegenerateBody.
  ///
  /// In fr, this message translates to:
  /// **'L\'ancien enregistrement Enable Banking deviendra inutilisable : il faudra partager le nouveau certificat et saisir un nouvel id d\'application.'**
  String get bankRegenerateBody;

  /// No description provided for @bankRegenerateConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Régénérer'**
  String get bankRegenerateConfirm;

  /// No description provided for @settingsBankAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une banque'**
  String get settingsBankAdd;

  /// No description provided for @settingsBankRenew.
  ///
  /// In fr, this message translates to:
  /// **'Renouveler l\'accès'**
  String get settingsBankRenew;

  /// No description provided for @settingsBankActive.
  ///
  /// In fr, this message translates to:
  /// **'Accès actif · renouveler avant le {date}'**
  String settingsBankActive(String date);

  /// No description provided for @bankAddTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une banque'**
  String get bankAddTitle;

  /// No description provided for @bankSearchLabel.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une banque'**
  String get bankSearchLabel;

  /// No description provided for @bankConnectError.
  ///
  /// In fr, this message translates to:
  /// **'La connexion à la banque a échoué. Réessayez.'**
  String get bankConnectError;

  /// No description provided for @bankConnectErrorState.
  ///
  /// In fr, this message translates to:
  /// **'Le retour de la banque ne correspond pas à la demande : connexion refusée.'**
  String get bankConnectErrorState;

  /// No description provided for @bankLinkTitle.
  ///
  /// In fr, this message translates to:
  /// **'Associer les comptes'**
  String get bankLinkTitle;

  /// No description provided for @bankLinkHelp.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez le compte de l\'app qui correspond à chaque compte bancaire.'**
  String get bankLinkHelp;

  /// No description provided for @bankLinkUnlinked.
  ///
  /// In fr, this message translates to:
  /// **'Non associé'**
  String get bankLinkUnlinked;

  /// No description provided for @bankLinkNewAccount.
  ///
  /// In fr, this message translates to:
  /// **'Nouveau compte'**
  String get bankLinkNewAccount;

  /// No description provided for @bankLinkSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get bankLinkSave;

  /// No description provided for @bankNewAccountName.
  ///
  /// In fr, this message translates to:
  /// **'Nom du compte'**
  String get bankNewAccountName;

  /// No description provided for @bankNewAccountSave.
  ///
  /// In fr, this message translates to:
  /// **'Créer le compte'**
  String get bankNewAccountSave;

  /// No description provided for @homeBankExpiry.
  ///
  /// In fr, this message translates to:
  /// **'Accès bancaire : renouvelez-le avant le {date}'**
  String homeBankExpiry(String date);

  /// No description provided for @reorderButton.
  ///
  /// In fr, this message translates to:
  /// **'Réorganiser'**
  String get reorderButton;

  /// No description provided for @reorderDone.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get reorderDone;

  /// No description provided for @reorderHandleTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Déplacer'**
  String get reorderHandleTooltip;

  /// No description provided for @syncKindGap.
  ///
  /// In fr, this message translates to:
  /// **'Écart de solde'**
  String get syncKindGap;

  /// No description provided for @syncGapApp.
  ///
  /// In fr, this message translates to:
  /// **'Solde app'**
  String get syncGapApp;

  /// No description provided for @settingsBankExpired.
  ///
  /// In fr, this message translates to:
  /// **'Accès expiré'**
  String get settingsBankExpired;

  /// No description provided for @syncErrorAuthDenied.
  ///
  /// In fr, this message translates to:
  /// **'Authentification refusée'**
  String get syncErrorAuthDenied;

  /// No description provided for @syncErrorExpired.
  ///
  /// In fr, this message translates to:
  /// **'Accès bancaire expiré'**
  String get syncErrorExpired;

  /// No description provided for @syncErrorUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Banque indisponible'**
  String get syncErrorUnavailable;

  /// No description provided for @syncErrorUnexpected.
  ///
  /// In fr, this message translates to:
  /// **'Erreur inattendue'**
  String get syncErrorUnexpected;

  /// No description provided for @syncImported.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} opération importée} other{{count} opérations importées}}'**
  String syncImported(int count);

  /// No description provided for @settingsLog.
  ///
  /// In fr, this message translates to:
  /// **'Journal'**
  String get settingsLog;

  /// No description provided for @logTitle.
  ///
  /// In fr, this message translates to:
  /// **'Journal'**
  String get logTitle;

  /// No description provided for @logEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Le journal est vide'**
  String get logEmpty;

  /// No description provided for @logExport.
  ///
  /// In fr, this message translates to:
  /// **'Exporter'**
  String get logExport;

  /// No description provided for @logClear.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get logClear;

  /// No description provided for @logClearTitle.
  ///
  /// In fr, this message translates to:
  /// **'Effacer le journal ?'**
  String get logClearTitle;

  /// No description provided for @logClearConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Effacer'**
  String get logClearConfirm;

  /// No description provided for @logLevelInfo.
  ///
  /// In fr, this message translates to:
  /// **'Info'**
  String get logLevelInfo;

  /// No description provided for @logLevelWarning.
  ///
  /// In fr, this message translates to:
  /// **'Avertissement'**
  String get logLevelWarning;

  /// No description provided for @logLevelError.
  ///
  /// In fr, this message translates to:
  /// **'Erreur'**
  String get logLevelError;

  /// No description provided for @logExported.
  ///
  /// In fr, this message translates to:
  /// **'Journal exporté'**
  String get logExported;

  /// No description provided for @labelTitle.
  ///
  /// In fr, this message translates to:
  /// **'Libellé'**
  String get labelTitle;

  /// No description provided for @labelHintEmpty.
  ///
  /// In fr, this message translates to:
  /// **'facultatif · vide : {name}'**
  String labelHintEmpty(String name);

  /// No description provided for @labelHintSuggestions.
  ///
  /// In fr, this message translates to:
  /// **'suggestions : catégorie, montant, date'**
  String get labelHintSuggestions;

  /// No description provided for @labelClearTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Effacer le libellé'**
  String get labelClearTooltip;

  /// No description provided for @labelSuggestionsSemantics.
  ///
  /// In fr, this message translates to:
  /// **'Libellés suggérés'**
  String get labelSuggestionsSemantics;

  /// No description provided for @labelFieldSemantics.
  ///
  /// In fr, this message translates to:
  /// **'Libellé'**
  String get labelFieldSemantics;

  /// No description provided for @settingsAutoBackup.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde automatique'**
  String get settingsAutoBackup;

  /// No description provided for @autoBackupOff.
  ///
  /// In fr, this message translates to:
  /// **'Désactivée'**
  String get autoBackupOff;

  /// No description provided for @autoBackupDaily.
  ///
  /// In fr, this message translates to:
  /// **'Chaque jour'**
  String get autoBackupDaily;

  /// No description provided for @autoBackupWeekly.
  ///
  /// In fr, this message translates to:
  /// **'Chaque semaine'**
  String get autoBackupWeekly;

  /// No description provided for @autoBackupDestination.
  ///
  /// In fr, this message translates to:
  /// **'Dossier sur le téléphone'**
  String get autoBackupDestination;

  /// No description provided for @autoBackupChooseFolder.
  ///
  /// In fr, this message translates to:
  /// **'Choisir un dossier'**
  String get autoBackupChooseFolder;

  /// No description provided for @autoBackupNow.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder maintenant'**
  String get autoBackupNow;

  /// No description provided for @autoBackupNotice.
  ///
  /// In fr, this message translates to:
  /// **'Contient vos opérations, sans les secrets bancaires. Les 10 dernières sont gardées.'**
  String get autoBackupNotice;

  /// No description provided for @autoBackupLastToday.
  ///
  /// In fr, this message translates to:
  /// **'dernière aujourd\'hui {time}'**
  String autoBackupLastToday(String time);

  /// No description provided for @autoBackupLastOn.
  ///
  /// In fr, this message translates to:
  /// **'dernière {date} {time}'**
  String autoBackupLastOn(String date, String time);

  /// No description provided for @autoBackupNever.
  ///
  /// In fr, this message translates to:
  /// **'aucune sauvegarde pour l\'instant'**
  String get autoBackupNever;

  /// No description provided for @autoBackupLastFailure.
  ///
  /// In fr, this message translates to:
  /// **'Dernier échec : {reason}'**
  String autoBackupLastFailure(String reason);

  /// No description provided for @autoBackupDone.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde effectuée'**
  String get autoBackupDone;

  /// No description provided for @autoBackupFailed.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde automatique impossible : {reason}'**
  String autoBackupFailed(String reason);

  /// No description provided for @autoBackupReasonFolderNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Dossier introuvable : choisissez-le de nouveau'**
  String get autoBackupReasonFolderNotFound;

  /// No description provided for @autoBackupReasonOther.
  ///
  /// In fr, this message translates to:
  /// **'écriture impossible'**
  String get autoBackupReasonOther;

  /// No description provided for @syncActionFixGap.
  ///
  /// In fr, this message translates to:
  /// **'Corriger l\'écart'**
  String get syncActionFixGap;

  /// No description provided for @gapAdjustLabel.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement de solde'**
  String get gapAdjustLabel;

  /// No description provided for @associationsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Associations'**
  String get associationsTitle;

  /// No description provided for @associationsCardSub.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} transaction bancaire non saisie} other{{count} transactions bancaires non saisies}}'**
  String associationsCardSub(int count);

  /// No description provided for @associationsCardAllLinked.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les transactions bancaires sont liées'**
  String get associationsCardAllLinked;

  /// No description provided for @associationsPillOpen.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} non saisie} other{{count} non saisies}}'**
  String associationsPillOpen(int count);

  /// No description provided for @associationsPillDone.
  ///
  /// In fr, this message translates to:
  /// **'Tout est lié'**
  String get associationsPillDone;

  /// No description provided for @associationsSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Historique de la banque · dernière synchro {when}'**
  String associationsSubtitle(String when);

  /// No description provided for @associationsWhenToday.
  ///
  /// In fr, this message translates to:
  /// **'aujourd\'hui {time}'**
  String associationsWhenToday(String time);

  /// No description provided for @associationsWhenOn.
  ///
  /// In fr, this message translates to:
  /// **'{date} {time}'**
  String associationsWhenOn(String date, String time);

  /// No description provided for @associationsNever.
  ///
  /// In fr, this message translates to:
  /// **'jamais'**
  String get associationsNever;

  /// No description provided for @associationsSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un libellé bancaire'**
  String get associationsSearchHint;

  /// No description provided for @associationsFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get associationsFilterAll;

  /// No description provided for @associationsFilterUnentered.
  ///
  /// In fr, this message translates to:
  /// **'Non saisies'**
  String get associationsFilterUnentered;

  /// No description provided for @associationsFilterLinked.
  ///
  /// In fr, this message translates to:
  /// **'Liées'**
  String get associationsFilterLinked;

  /// No description provided for @associationsCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} transaction · banque} other{{count} transactions · banque}}'**
  String associationsCount(int count);

  /// No description provided for @associationsLinkedCount.
  ///
  /// In fr, this message translates to:
  /// **'{linked} / {total} liées'**
  String associationsLinkedCount(int linked, int total);

  /// No description provided for @associationsNotEntered.
  ///
  /// In fr, this message translates to:
  /// **'non saisie dans l\'app'**
  String get associationsNotEntered;

  /// No description provided for @associationsNotEnteredLabel.
  ///
  /// In fr, this message translates to:
  /// **'Non saisie dans l\'app'**
  String get associationsNotEnteredLabel;

  /// No description provided for @associationsLinkedTo.
  ///
  /// In fr, this message translates to:
  /// **'Liée à « {label} »'**
  String associationsLinkedTo(String label);

  /// No description provided for @associationsEmptyUnentered.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les transactions bancaires sont saisies.'**
  String get associationsEmptyUnentered;

  /// No description provided for @associationsEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune transaction'**
  String get associationsEmpty;

  /// No description provided for @associationsHelp.
  ///
  /// In fr, this message translates to:
  /// **'Touchez une transaction bancaire pour l\'associer à une opération de l\'app. Une opération associée garde sa date ; si son montant diffère de la banque, l\'app propose de le corriger.'**
  String get associationsHelp;

  /// No description provided for @associationsDrawerTitle.
  ///
  /// In fr, this message translates to:
  /// **'Transaction bancaire'**
  String get associationsDrawerTitle;

  /// No description provided for @drawerBankTag.
  ///
  /// In fr, this message translates to:
  /// **'BANQUE'**
  String get drawerBankTag;

  /// No description provided for @drawerLinkedTag.
  ///
  /// In fr, this message translates to:
  /// **'LIÉE'**
  String get drawerLinkedTag;

  /// No description provided for @drawerBankMeta.
  ///
  /// In fr, this message translates to:
  /// **'{date} · {account} · Réf. {reference}'**
  String drawerBankMeta(String date, String account, String reference);

  /// No description provided for @drawerLinkedMeta.
  ///
  /// In fr, this message translates to:
  /// **'{date} ({shift}) · {account} · {amount}'**
  String drawerLinkedMeta(
    String date,
    String shift,
    String account,
    String amount,
  );

  /// No description provided for @drawerShiftSame.
  ///
  /// In fr, this message translates to:
  /// **'même jour'**
  String get drawerShiftSame;

  /// No description provided for @drawerShiftDays.
  ///
  /// In fr, this message translates to:
  /// **'{value} j'**
  String drawerShiftDays(String value);

  /// No description provided for @drawerUnlink.
  ///
  /// In fr, this message translates to:
  /// **'Délier'**
  String get drawerUnlink;

  /// No description provided for @drawerAuto.
  ///
  /// In fr, this message translates to:
  /// **'Lier automatiquement'**
  String get drawerAuto;

  /// No description provided for @drawerAutoSub.
  ///
  /// In fr, this message translates to:
  /// **'« {label} » · {date} ({shift}) · {amount}'**
  String drawerAutoSub(String label, String date, String shift, String amount);

  /// No description provided for @drawerAutoElsewhere.
  ///
  /// In fr, this message translates to:
  /// **' · déjà liée ailleurs : l\'ancien lien sera défait'**
  String get drawerAutoElsewhere;

  /// No description provided for @drawerAutoNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération du même montant à 3 jours près : choisissez-la dans la liste'**
  String get drawerAutoNone;

  /// No description provided for @drawerAutoDone.
  ///
  /// In fr, this message translates to:
  /// **'Déjà liée à l\'opération la plus probable'**
  String get drawerAutoDone;

  /// No description provided for @drawerChoose.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une opération'**
  String get drawerChoose;

  /// No description provided for @drawerChooseSub.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les opérations de l\'app, même celles déjà liées'**
  String get drawerChooseSub;

  /// No description provided for @drawerAdd.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter comme nouvelle opération'**
  String get drawerAdd;

  /// No description provided for @drawerAddSub.
  ///
  /// In fr, this message translates to:
  /// **'{category} ({origin}) · {amount} · {date}, modifiable ensuite'**
  String drawerAddSub(
    String category,
    String origin,
    String amount,
    String date,
  );

  /// No description provided for @drawerOriginRule.
  ///
  /// In fr, this message translates to:
  /// **'règle {pattern}'**
  String drawerOriginRule(String pattern);

  /// No description provided for @drawerOriginFallback.
  ///
  /// In fr, this message translates to:
  /// **'par défaut'**
  String get drawerOriginFallback;

  /// No description provided for @drawerAddLinked.
  ///
  /// In fr, this message translates to:
  /// **'Déjà liée : déliez-la pour en faire une nouvelle opération'**
  String get drawerAddLinked;

  /// No description provided for @drawerNote.
  ///
  /// In fr, this message translates to:
  /// **'Automatique : même montant, au plus 3 jours d\'écart avant ou après, même sur le mois précédent ; la plus proche en date l\'emporte.'**
  String get drawerNote;

  /// No description provided for @drawerBack.
  ///
  /// In fr, this message translates to:
  /// **'Retour aux options'**
  String get drawerBack;

  /// No description provided for @drawerSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une opération'**
  String get drawerSearchHint;

  /// No description provided for @drawerPickNote.
  ///
  /// In fr, this message translates to:
  /// **'Une opération déjà liée perd son ancien lien. Si le montant diffère, vous confirmez la correction avant de lier.'**
  String get drawerPickNote;

  /// No description provided for @drawerPickEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune opération'**
  String get drawerPickEmpty;

  /// No description provided for @drawerSameAmount.
  ///
  /// In fr, this message translates to:
  /// **'même montant'**
  String get drawerSameAmount;

  /// No description provided for @drawerLinkedToBank.
  ///
  /// In fr, this message translates to:
  /// **'liée à {label}'**
  String drawerLinkedToBank(String label);

  /// No description provided for @drawerLinkedHere.
  ///
  /// In fr, this message translates to:
  /// **'liée à cette transaction'**
  String get drawerLinkedHere;

  /// No description provided for @drawerMismatchTitle.
  ///
  /// In fr, this message translates to:
  /// **'Montants différents'**
  String get drawerMismatchTitle;

  /// No description provided for @drawerMismatchBody.
  ///
  /// In fr, this message translates to:
  /// **'« {label} » vaut {app} dans l\'app et {bank} à la banque (écart {gap}). En liant, l\'opération de l\'app sera corrigée à {bank}.'**
  String drawerMismatchBody(String label, String app, String bank, String gap);

  /// No description provided for @drawerMismatchConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Lier et corriger'**
  String get drawerMismatchConfirm;

  /// No description provided for @drawerToastLinked.
  ///
  /// In fr, this message translates to:
  /// **'« {label} » liée'**
  String drawerToastLinked(String label);

  /// No description provided for @drawerToastCorrected.
  ///
  /// In fr, this message translates to:
  /// **' · montant corrigé à {amount}'**
  String drawerToastCorrected(String amount);

  /// No description provided for @drawerToastReplaced.
  ///
  /// In fr, this message translates to:
  /// **' · ancien lien défait'**
  String get drawerToastReplaced;

  /// No description provided for @drawerToastUnlinked.
  ///
  /// In fr, this message translates to:
  /// **'« {label} » déliée de la banque'**
  String drawerToastUnlinked(String label);

  /// No description provided for @drawerToastAdded.
  ///
  /// In fr, this message translates to:
  /// **'« {label} » ajoutée dans {category} et liée'**
  String drawerToastAdded(String label, String category);

  /// No description provided for @drawerUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get drawerUndo;

  /// No description provided for @syncCounterUnentered.
  ///
  /// In fr, this message translates to:
  /// **'Non saisies'**
  String get syncCounterUnentered;

  /// No description provided for @syncGapBankLabel.
  ///
  /// In fr, this message translates to:
  /// **'Solde banque'**
  String get syncGapBankLabel;

  /// No description provided for @syncGapPending.
  ///
  /// In fr, this message translates to:
  /// **'En attente'**
  String get syncGapPending;

  /// No description provided for @syncGapAbsent.
  ///
  /// In fr, this message translates to:
  /// **'Introuvables'**
  String get syncGapAbsent;

  /// No description provided for @syncGapUnentered.
  ///
  /// In fr, this message translates to:
  /// **'Non saisies'**
  String get syncGapUnentered;

  /// No description provided for @syncGapPendingHint.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} saisie attend sa transaction à la banque} other{{n} saisies attendent leur transaction à la banque}}'**
  String syncGapPendingHint(int n);

  /// No description provided for @syncGapAbsentHint.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} saisie introuvable à la banque} other{{n} saisies introuvables à la banque}}'**
  String syncGapAbsentHint(int n);

  /// No description provided for @syncGapUnenteredHint.
  ///
  /// In fr, this message translates to:
  /// **'{n, plural, one{{n} transaction bancaire non saisie} other{{n} transactions bancaires non saisies}}'**
  String syncGapUnenteredHint(int n);

  /// No description provided for @syncGapMore.
  ///
  /// In fr, this message translates to:
  /// **'L\'app affiche {amount} de plus que la banque. Associez les transactions pour l\'expliquer, ou corrigez l\'écart.'**
  String syncGapMore(String amount);

  /// No description provided for @syncGapLess.
  ///
  /// In fr, this message translates to:
  /// **'L\'app affiche {amount} de moins que la banque. Associez les transactions pour l\'expliquer, ou corrigez l\'écart.'**
  String syncGapLess(String amount);

  /// No description provided for @syncGapEqual.
  ///
  /// In fr, this message translates to:
  /// **'Les soldes de l\'app et de la banque sont identiques.'**
  String get syncGapEqual;

  /// No description provided for @syncGapFixed.
  ///
  /// In fr, this message translates to:
  /// **'Écart corrigé · ajustement de {amount}'**
  String syncGapFixed(String amount);

  /// No description provided for @syncAdjustPill.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement de solde'**
  String get syncAdjustPill;

  /// No description provided for @syncAdjustTitle.
  ///
  /// In fr, this message translates to:
  /// **'Corriger l\'écart ?'**
  String get syncAdjustTitle;

  /// No description provided for @syncAdjustSub.
  ///
  /// In fr, this message translates to:
  /// **'{category} · {account} · aujourd\'hui'**
  String syncAdjustSub(String category, String account);

  /// No description provided for @syncAdjustBody.
  ///
  /// In fr, this message translates to:
  /// **'Cette opération sera créée pour aligner le {account} sur la banque ({balance}).'**
  String syncAdjustBody(String account, String balance);

  /// No description provided for @syncAdjustRemaining.
  ///
  /// In fr, this message translates to:
  /// **'Il reste {unentered} non saisies, {absent} introuvables, {pending} en attente : associez-les d\'abord si elles expliquent l\'écart.'**
  String syncAdjustRemaining(int unentered, int absent, int pending);

  /// No description provided for @syncAdjustConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Créer l\'ajustement'**
  String get syncAdjustConfirm;

  /// No description provided for @syncAdjustToast.
  ///
  /// In fr, this message translates to:
  /// **'Ajustement de {amount} ajouté dans {category}'**
  String syncAdjustToast(String amount, String category);

  /// No description provided for @drawerMismatchBadge.
  ///
  /// In fr, this message translates to:
  /// **'Écart de montant'**
  String get drawerMismatchBadge;

  /// No description provided for @bankDeleteButton.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer de l\'historique'**
  String get bankDeleteButton;

  /// No description provided for @bankDeleteBadge.
  ///
  /// In fr, this message translates to:
  /// **'Historique de la banque'**
  String get bankDeleteBadge;

  /// No description provided for @bankDeleteTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer de l\'historique ?'**
  String get bankDeleteTitle;

  /// No description provided for @bankDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer'**
  String get bankDeleteConfirm;

  /// No description provided for @bankDeleteMessage.
  ///
  /// In fr, this message translates to:
  /// **'La transaction disparaît de l\'historique de l\'app, pas de la banque. Une prochaine synchro peut la remettre si la banque la renvoie encore.'**
  String get bankDeleteMessage;

  /// No description provided for @bankDeleteMessageLinked.
  ///
  /// In fr, this message translates to:
  /// **'La transaction disparaît de l\'historique de l\'app, pas de la banque. « {label} » est conservée et déliée. Une prochaine synchro peut la remettre si la banque la renvoie encore.'**
  String bankDeleteMessageLinked(String label);

  /// No description provided for @bankDeleteToast.
  ///
  /// In fr, this message translates to:
  /// **'Transaction supprimée de l\'historique'**
  String get bankDeleteToast;

  /// No description provided for @bankPurgeTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'historique sur une période'**
  String get bankPurgeTooltip;

  /// No description provided for @bankPurgeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer l\'historique'**
  String get bankPurgeTitle;

  /// No description provided for @bankPurgeSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Transactions bancaires conservées dans l\'app · {account}'**
  String bankPurgeSubtitle(String account);

  /// No description provided for @bankPurgeAllAccounts.
  ///
  /// In fr, this message translates to:
  /// **'tous les comptes'**
  String get bankPurgeAllAccounts;

  /// No description provided for @bankPurgeFrom.
  ///
  /// In fr, this message translates to:
  /// **'Du'**
  String get bankPurgeFrom;

  /// No description provided for @bankPurgeTo.
  ///
  /// In fr, this message translates to:
  /// **'Au'**
  String get bankPurgeTo;

  /// No description provided for @bankPurgeCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} transaction bancaire} other{{count} transactions bancaires}}'**
  String bankPurgeCount(int count);

  /// No description provided for @bankPurgeNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucune transaction sur cette période'**
  String get bankPurgeNone;

  /// No description provided for @bankPurgeNoneHint.
  ///
  /// In fr, this message translates to:
  /// **'Changez les dates ou le compte'**
  String get bankPurgeNoneHint;

  /// No description provided for @bankPurgeBreakdown.
  ///
  /// In fr, this message translates to:
  /// **'{linked, plural, =0{aucune liée} one{{linked} liée} other{{linked} liées}} · {unentered, plural, one{{unentered} non saisie} other{{unentered} non saisies}}'**
  String bankPurgeBreakdown(int linked, int unentered);

  /// No description provided for @bankPurgeNote.
  ///
  /// In fr, this message translates to:
  /// **'Les opérations de l\'app ne sont jamais supprimées : celles liées à ces transactions sont seulement déliées.'**
  String get bankPurgeNote;

  /// No description provided for @bankPurgeButton.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {count, plural, one{{count} transaction} other{{count} transactions}}'**
  String bankPurgeButton(int count);

  /// No description provided for @bankPurgeAskTitle.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer {count, plural, one{{count} transaction bancaire} other{{count} transactions bancaires}} ?'**
  String bankPurgeAskTitle(int count);

  /// No description provided for @bankPurgeAskMessage.
  ///
  /// In fr, this message translates to:
  /// **'{period}. Elles disparaissent de l\'historique de l\'app, pas de la banque{linked, plural, =0{} one{ ; {linked} opération liée est conservée et déliée} other{ ; {linked} opérations liées sont conservées et déliées}}. Une prochaine synchro peut remettre celles que la banque renvoie encore.'**
  String bankPurgeAskMessage(String period, int linked);

  /// No description provided for @bankPurgePeriod.
  ///
  /// In fr, this message translates to:
  /// **'Du {from} au {to} · {account}'**
  String bankPurgePeriod(String from, String to, String account);

  /// No description provided for @bankPurgeToast.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} transaction supprimée} other{{count} transactions supprimées}} de l\'historique'**
  String bankPurgeToast(int count);

  /// No description provided for @shiftSheetTitle.
  ///
  /// In fr, this message translates to:
  /// **'Prochaine échéance'**
  String get shiftSheetTitle;

  /// No description provided for @shiftSheetDue.
  ///
  /// In fr, this message translates to:
  /// **'{label} · prévue le {date}'**
  String shiftSheetDue(String label, String date);

  /// No description provided for @shiftScopeOne.
  ///
  /// In fr, this message translates to:
  /// **'Cette échéance'**
  String get shiftScopeOne;

  /// No description provided for @shiftScopeSeries.
  ///
  /// In fr, this message translates to:
  /// **'Toute la série'**
  String get shiftScopeSeries;

  /// No description provided for @shiftEffectUnchanged.
  ///
  /// In fr, this message translates to:
  /// **'Date inchangée : le {date}'**
  String shiftEffectUnchanged(String date);

  /// No description provided for @shiftEffectOne.
  ///
  /// In fr, this message translates to:
  /// **'Seulement le {from} → le {to}'**
  String shiftEffectOne(String from, String to);

  /// No description provided for @shiftEffectOneNoteMonthly.
  ///
  /// In fr, this message translates to:
  /// **'Les échéances suivantes restent le {day} de chaque mois.'**
  String shiftEffectOneNoteMonthly(int day);

  /// No description provided for @shiftEffectOneNote.
  ///
  /// In fr, this message translates to:
  /// **'Les échéances suivantes ne bougent pas.'**
  String get shiftEffectOneNote;

  /// No description provided for @shiftEffectSeriesMonthly.
  ///
  /// In fr, this message translates to:
  /// **'À partir du {date} : le {day} de chaque mois'**
  String shiftEffectSeriesMonthly(String date, int day);

  /// No description provided for @shiftEffectSeries.
  ///
  /// In fr, this message translates to:
  /// **'À partir du {date}'**
  String shiftEffectSeries(String date);

  /// No description provided for @shiftEffectSeriesNote.
  ///
  /// In fr, this message translates to:
  /// **'Toutes les échéances à venir suivent la nouvelle date. Les opérations déjà créées ne bougent pas.'**
  String get shiftEffectSeriesNote;

  /// No description provided for @shiftEffectLastDay.
  ///
  /// In fr, this message translates to:
  /// **'Les mois plus courts, l\'échéance tombe le dernier jour du mois.'**
  String get shiftEffectLastDay;

  /// No description provided for @shiftEffectOnce.
  ///
  /// In fr, this message translates to:
  /// **'Nouvelle échéance : le {date}'**
  String shiftEffectOnce(String date);

  /// No description provided for @shiftHintOne.
  ///
  /// In fr, this message translates to:
  /// **'décalée du {from} · les suivantes ne bougent pas'**
  String shiftHintOne(String from);

  /// No description provided for @shiftHintSeries.
  ///
  /// In fr, this message translates to:
  /// **'série décalée à partir du {date}'**
  String shiftHintSeries(String date);

  /// No description provided for @shiftSavedOne.
  ///
  /// In fr, this message translates to:
  /// **'Échéance du {from} décalée au {to} · les suivantes ne bougent pas'**
  String shiftSavedOne(String from, String to);

  /// No description provided for @shiftSavedSeries.
  ///
  /// In fr, this message translates to:
  /// **'Échéances décalées à partir du {date} · prévisions mises à jour'**
  String shiftSavedSeries(String date);

  /// No description provided for @scheduledShifted.
  ///
  /// In fr, this message translates to:
  /// **'Décalée · prévue le {date} · {account}'**
  String scheduledShifted(String date, String account);

  /// No description provided for @settingsBankHelp.
  ///
  /// In fr, this message translates to:
  /// **'Comment connecter ma banque ?'**
  String get settingsBankHelp;

  /// No description provided for @bankHelpLink.
  ///
  /// In fr, this message translates to:
  /// **'Aide pas à pas pour connecter ma banque'**
  String get bankHelpLink;

  /// No description provided for @bankHelpTitle.
  ///
  /// In fr, this message translates to:
  /// **'Connecter votre banque'**
  String get bankHelpTitle;

  /// No description provided for @bankHelpProgress.
  ///
  /// In fr, this message translates to:
  /// **'{done} / 6 étapes'**
  String bankHelpProgress(int done);

  /// No description provided for @bankHelpComplete.
  ///
  /// In fr, this message translates to:
  /// **'Terminé'**
  String get bankHelpComplete;

  /// No description provided for @bankHelpIntro.
  ///
  /// In fr, this message translates to:
  /// **'La connexion se fait en six étapes, en partie dans l\'app et en partie dans le Control Panel d\'Enable Banking. Comptez environ dix minutes, une seule fois.'**
  String get bankHelpIntro;

  /// No description provided for @bankHelpDone.
  ///
  /// In fr, this message translates to:
  /// **'C\'est fait · étape suivante'**
  String get bankHelpDone;

  /// No description provided for @bankHelpStep1Title.
  ///
  /// In fr, this message translates to:
  /// **'Créer un compte Enable Banking'**
  String get bankHelpStep1Title;

  /// No description provided for @bankHelpStep1Where.
  ///
  /// In fr, this message translates to:
  /// **'Sur enablebanking.com'**
  String get bankHelpStep1Where;

  /// No description provided for @bankHelpStep1Body.
  ///
  /// In fr, this message translates to:
  /// **'Connectez-vous avec votre e-mail : le compte est créé à la première connexion, par un lien reçu par e-mail. C\'est gratuit pour vos propres comptes.'**
  String get bankHelpStep1Body;

  /// No description provided for @bankHelpStep1Action.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir le Control Panel'**
  String get bankHelpStep1Action;

  /// No description provided for @bankHelpStep2Title.
  ///
  /// In fr, this message translates to:
  /// **'Générer la clé dans l\'app'**
  String get bankHelpStep2Title;

  /// No description provided for @bankHelpStep2Where.
  ///
  /// In fr, this message translates to:
  /// **'Dans l\'app'**
  String get bankHelpStep2Where;

  /// No description provided for @bankHelpStep2Body.
  ///
  /// In fr, this message translates to:
  /// **'Touchez « Générer et sauvegarder », choisissez une phrase de passe de 12 caractères au moins, puis « Partager le certificat ».'**
  String get bankHelpStep2Body;

  /// No description provided for @bankHelpStep2Action.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la configuration'**
  String get bankHelpStep2Action;

  /// No description provided for @bankHelpStep3Title.
  ///
  /// In fr, this message translates to:
  /// **'Déclarer l\'application'**
  String get bankHelpStep3Title;

  /// No description provided for @bankHelpStep3Where.
  ///
  /// In fr, this message translates to:
  /// **'Control Panel › API applications'**
  String get bankHelpStep3Where;

  /// No description provided for @bankHelpStep3Body.
  ///
  /// In fr, this message translates to:
  /// **'Créez une application, renseignez les champs ci-dessous, puis validez par « Register ».'**
  String get bankHelpStep3Body;

  /// No description provided for @bankHelpField1.
  ///
  /// In fr, this message translates to:
  /// **'Environnement : Production'**
  String get bankHelpField1;

  /// No description provided for @bankHelpField2.
  ///
  /// In fr, this message translates to:
  /// **'Nom : celui que vous voulez'**
  String get bankHelpField2;

  /// No description provided for @bankHelpField3.
  ///
  /// In fr, this message translates to:
  /// **'Description : visible au moment du consentement'**
  String get bankHelpField3;

  /// No description provided for @bankHelpField4.
  ///
  /// In fr, this message translates to:
  /// **'Clé : fournissez votre propre clé publique, le certificat de l\'étape 2, et non « Generate in the browser »'**
  String get bankHelpField4;

  /// No description provided for @bankHelpField5.
  ///
  /// In fr, this message translates to:
  /// **'URL de redirection'**
  String get bankHelpField5;

  /// No description provided for @bankHelpField6.
  ///
  /// In fr, this message translates to:
  /// **'Politique de confidentialité'**
  String get bankHelpField6;

  /// No description provided for @bankHelpField7.
  ///
  /// In fr, this message translates to:
  /// **'Conditions d\'utilisation'**
  String get bankHelpField7;

  /// No description provided for @bankHelpField8.
  ///
  /// In fr, this message translates to:
  /// **'E-mail de protection des données : le vôtre'**
  String get bankHelpField8;

  /// No description provided for @bankHelpCopy.
  ///
  /// In fr, this message translates to:
  /// **'Copier'**
  String get bankHelpCopy;

  /// No description provided for @bankHelpCopiedRedirect.
  ///
  /// In fr, this message translates to:
  /// **'URL de redirection copiée'**
  String get bankHelpCopiedRedirect;

  /// No description provided for @bankHelpCopiedPrivacy.
  ///
  /// In fr, this message translates to:
  /// **'URL de la politique de confidentialité copiée'**
  String get bankHelpCopiedPrivacy;

  /// No description provided for @bankHelpCopiedTerms.
  ///
  /// In fr, this message translates to:
  /// **'URL des conditions d\'utilisation copiée'**
  String get bankHelpCopiedTerms;

  /// No description provided for @bankHelpStep4Title.
  ///
  /// In fr, this message translates to:
  /// **'Activer en liant ses comptes'**
  String get bankHelpStep4Title;

  /// No description provided for @bankHelpStep4Where.
  ///
  /// In fr, this message translates to:
  /// **'Control Panel › votre application'**
  String get bankHelpStep4Where;

  /// No description provided for @bankHelpStep4Body.
  ///
  /// In fr, this message translates to:
  /// **'Une application de production commence « Inactive ». Touchez « Activate by linking accounts » : elle passe « Active » en mode restreint, limitée aux comptes liés.'**
  String get bankHelpStep4Body;

  /// No description provided for @bankHelpStep4Tip.
  ///
  /// In fr, this message translates to:
  /// **'Ce lien n\'autorise que ces comptes. La connexion de l\'app se fait à l\'étape 6.'**
  String get bankHelpStep4Tip;

  /// No description provided for @bankHelpStep5Title.
  ///
  /// In fr, this message translates to:
  /// **'Saisir l\'id d\'application'**
  String get bankHelpStep5Title;

  /// No description provided for @bankHelpStep5Where.
  ///
  /// In fr, this message translates to:
  /// **'Dans l\'app'**
  String get bankHelpStep5Where;

  /// No description provided for @bankHelpStep5Body.
  ///
  /// In fr, this message translates to:
  /// **'Copiez l\'id de l\'application dans le Control Panel (un UUID de 36 caractères) et saisissez-le dans la feuille de configuration.'**
  String get bankHelpStep5Body;

  /// No description provided for @bankHelpStep5Action.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir la configuration'**
  String get bankHelpStep5Action;

  /// No description provided for @bankHelpStep6Title.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter sa banque'**
  String get bankHelpStep6Title;

  /// No description provided for @bankHelpStep6Where.
  ///
  /// In fr, this message translates to:
  /// **'Dans l\'app'**
  String get bankHelpStep6Where;

  /// No description provided for @bankHelpStep6Body.
  ///
  /// In fr, this message translates to:
  /// **'Touchez « Ajouter une banque », choisissez-la, puis associez ses comptes à ceux de l\'app. L\'accès dure jusqu\'à 180 jours, selon la banque.'**
  String get bankHelpStep6Body;

  /// No description provided for @bankHelpStep6Action.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une banque'**
  String get bankHelpStep6Action;

  /// No description provided for @bankHelpFaqTitle.
  ///
  /// In fr, this message translates to:
  /// **'En cas de souci'**
  String get bankHelpFaqTitle;

  /// No description provided for @bankHelpFaq1Q.
  ///
  /// In fr, this message translates to:
  /// **'Ma banque n\'apparaît pas dans la liste'**
  String get bankHelpFaq1Q;

  /// No description provided for @bankHelpFaq1A.
  ///
  /// In fr, this message translates to:
  /// **'Cherchez-la par son nom commercial et vérifiez le pays. Si elle manque toujours, Enable Banking ne la prend pas encore en charge.'**
  String get bankHelpFaq1A;

  /// No description provided for @bankHelpFaq2Q.
  ///
  /// In fr, this message translates to:
  /// **'Je reste sur la page de retour'**
  String get bankHelpFaq2Q;

  /// No description provided for @bankHelpFaq2A.
  ///
  /// In fr, this message translates to:
  /// **'Touchez « Ouvrir Budget » sur cette page. Si rien ne se passe, vérifiez que l\'URL de redirection du Control Panel est exactement celle de l\'étape 3.'**
  String get bankHelpFaq2A;

  /// No description provided for @bankHelpFaq3Q.
  ///
  /// In fr, this message translates to:
  /// **'La clé est à régénérer'**
  String get bankHelpFaq3Q;

  /// No description provided for @bankHelpFaq3A.
  ///
  /// In fr, this message translates to:
  /// **'Si le téléphone a changé ses empreintes ou son code, la clé devient inutilisable. Dans Réglages › Connexion bancaire, régénérez-la, puis refaites les étapes 3 à 5.'**
  String get bankHelpFaq3A;

  /// No description provided for @bankHelpFaq4Q.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès a expiré'**
  String get bankHelpFaq4Q;

  /// No description provided for @bankHelpFaq4A.
  ///
  /// In fr, this message translates to:
  /// **'L\'accès bancaire dure jusqu\'à 180 jours. Dans Réglages › Connexion bancaire, touchez « Renouveler » pour le prolonger.'**
  String get bankHelpFaq4A;

  /// No description provided for @bankHelpFaq5Q.
  ///
  /// In fr, this message translates to:
  /// **'Pourquoi l\'empreinte à chaque synchro ?'**
  String get bankHelpFaq5Q;

  /// No description provided for @bankHelpFaq5A.
  ///
  /// In fr, this message translates to:
  /// **'La clé qui signe les demandes est protégée par votre empreinte ou votre code : personne d\'autre ne peut synchroniser vos comptes depuis ce téléphone.'**
  String get bankHelpFaq5A;

  /// No description provided for @bankHelpFooter.
  ///
  /// In fr, this message translates to:
  /// **'Lecture seule : aucun paiement n\'est possible. L\'app ne voit jamais vos identifiants bancaires.'**
  String get bankHelpFooter;

  /// No description provided for @savingsAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte d\'épargne'**
  String get savingsAccountTitle;

  /// No description provided for @savingsAccountHint.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui entre sur ce compte compte comme mis de côté dans Statistiques › Épargne.'**
  String get savingsAccountHint;

  /// No description provided for @jointAccountTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte joint'**
  String get jointAccountTitle;

  /// No description provided for @jointAccountHint.
  ///
  /// In fr, this message translates to:
  /// **'Chaque opération de ce compte indique qui l\'a faite.'**
  String get jointAccountHint;

  /// No description provided for @personMe.
  ///
  /// In fr, this message translates to:
  /// **'Moi'**
  String get personMe;

  /// No description provided for @personOther.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre'**
  String get personOther;

  /// No description provided for @doneByTitle.
  ///
  /// In fr, this message translates to:
  /// **'Fait par'**
  String get doneByTitle;

  /// No description provided for @doneByUnset.
  ///
  /// In fr, this message translates to:
  /// **'à préciser'**
  String get doneByUnset;

  /// No description provided for @doneBySemantics.
  ///
  /// In fr, this message translates to:
  /// **'Fait par {name}'**
  String doneBySemantics(String name);

  /// No description provided for @jointShareEntry.
  ///
  /// In fr, this message translates to:
  /// **'Partager avec un autre téléphone'**
  String get jointShareEntry;

  /// No description provided for @jointSharedWith.
  ///
  /// In fr, this message translates to:
  /// **'Partagé avec {name}'**
  String jointSharedWith(String name);

  /// No description provided for @jointCardUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'Partagé avec {name} · à jour'**
  String jointCardUpToDate(String name);

  /// No description provided for @jointCardOffline.
  ///
  /// In fr, this message translates to:
  /// **'Partagé avec {name} · hors ligne'**
  String jointCardOffline(String name);

  /// No description provided for @jointCardToChoose.
  ///
  /// In fr, this message translates to:
  /// **'Partagé avec {name} · {count} à choisir'**
  String jointCardToChoose(String name, int count);

  /// No description provided for @jointCardUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Partagé avec {name} · mise à jour requise'**
  String jointCardUpdate(String name);

  /// No description provided for @jointEntry.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name}'**
  String jointEntry(String name);

  /// No description provided for @jointEntrySynced.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name} · synchro {time}'**
  String jointEntrySynced(String name, String time);

  /// No description provided for @jointEntryNotFound.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name} · introuvable'**
  String jointEntryNotFound(String name);

  /// No description provided for @jointStatusUpToDate.
  ///
  /// In fr, this message translates to:
  /// **'À jour'**
  String get jointStatusUpToDate;

  /// No description provided for @jointStatusOffline.
  ///
  /// In fr, this message translates to:
  /// **'Hors ligne'**
  String get jointStatusOffline;

  /// No description provided for @jointStatusToChoose.
  ///
  /// In fr, this message translates to:
  /// **'{count} à choisir'**
  String jointStatusToChoose(int count);

  /// No description provided for @jointStatusUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Mise à jour requise'**
  String get jointStatusUpdate;

  /// No description provided for @jointIntroTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le même compte joint sur deux téléphones'**
  String get jointIntroTitle;

  /// No description provided for @jointIntroBody.
  ///
  /// In fr, this message translates to:
  /// **'Ce que l\'un saisit apparaît chez l\'autre. Les téléphones se parlent directement, sans serveur, quand Budget est ouvert sur les deux et qu\'ils sont sur le même Wi-Fi.'**
  String get jointIntroBody;

  /// No description provided for @jointShowQr.
  ///
  /// In fr, this message translates to:
  /// **'Afficher mon QR code'**
  String get jointShowQr;

  /// No description provided for @jointScan.
  ///
  /// In fr, this message translates to:
  /// **'Scanner le QR code de l\'autre'**
  String get jointScan;

  /// No description provided for @jointPhoneOf.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name}'**
  String jointPhoneOf(String name);

  /// No description provided for @jointLastSync.
  ///
  /// In fr, this message translates to:
  /// **'Dernière synchro {when}'**
  String jointLastSync(String when);

  /// No description provided for @jointNever.
  ///
  /// In fr, this message translates to:
  /// **'jamais'**
  String get jointNever;

  /// No description provided for @jointWhenToday.
  ///
  /// In fr, this message translates to:
  /// **'aujourd\'hui {time}'**
  String jointWhenToday(String time);

  /// No description provided for @jointWhenYesterday.
  ///
  /// In fr, this message translates to:
  /// **'hier {time}'**
  String jointWhenYesterday(String time);

  /// No description provided for @jointWhenOn.
  ///
  /// In fr, this message translates to:
  /// **'le {date} à {time}'**
  String jointWhenOn(String date, String time);

  /// No description provided for @jointNotFoundTitle.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name} introuvable.'**
  String jointNotFoundTitle(String name);

  /// No description provided for @jointNotFoundBody.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrez Budget sur les deux téléphones, sur le même Wi-Fi.'**
  String get jointNotFoundBody;

  /// No description provided for @jointWaiting.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{{count} modification partira à la prochaine synchro.} other{{count} modifications partiront à la prochaine synchro.}}'**
  String jointWaiting(int count);

  /// No description provided for @jointSyncNow.
  ///
  /// In fr, this message translates to:
  /// **'Synchroniser maintenant'**
  String get jointSyncNow;

  /// No description provided for @jointSyncing.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation…'**
  String get jointSyncing;

  /// No description provided for @jointAutoNote.
  ///
  /// In fr, this message translates to:
  /// **'Automatique à l\'ouverture et après chaque modification, quand Budget est ouvert sur les deux téléphones, sur le même Wi-Fi.'**
  String get jointAutoNote;

  /// No description provided for @jointToChoose.
  ///
  /// In fr, this message translates to:
  /// **'À choisir'**
  String get jointToChoose;

  /// No description provided for @jointSharedTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui est partagé'**
  String get jointSharedTitle;

  /// No description provided for @jointSharedBody.
  ///
  /// In fr, this message translates to:
  /// **'Les opérations du compte joint, qui les a faites et leur catégorie, ses paiements programmés, son solde et son budget.'**
  String get jointSharedBody;

  /// No description provided for @jointPrivateTitle.
  ///
  /// In fr, this message translates to:
  /// **'Ce qui ne part jamais'**
  String get jointPrivateTitle;

  /// No description provided for @jointPrivateBody.
  ///
  /// In fr, this message translates to:
  /// **'Vos autres comptes, leur nom et leur solde, vos budgets par catégorie et votre accès à la banque. Un virement depuis un compte personnel arrive sans dire lequel.'**
  String get jointPrivateBody;

  /// No description provided for @jointStop.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter le partage'**
  String get jointStop;

  /// No description provided for @jointStopTitle.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter le partage ?'**
  String get jointStopTitle;

  /// No description provided for @jointStopBody.
  ///
  /// In fr, this message translates to:
  /// **'Chaque téléphone garde sa copie du compte joint, mais les changements ne passent plus de l\'un à l\'autre. Pour reprendre, il faudra associer les téléphones à nouveau.'**
  String get jointStopBody;

  /// No description provided for @jointStopOk.
  ///
  /// In fr, this message translates to:
  /// **'Arrêter'**
  String get jointStopOk;

  /// No description provided for @jointSynced.
  ///
  /// In fr, this message translates to:
  /// **'Compte joint à jour sur les deux téléphones'**
  String get jointSynced;

  /// No description provided for @jointNotFoundToast.
  ///
  /// In fr, this message translates to:
  /// **'Téléphone de {name} introuvable'**
  String jointNotFoundToast(String name);

  /// No description provided for @jointStopped.
  ///
  /// In fr, this message translates to:
  /// **'Partage arrêté · vos opérations restent ici'**
  String get jointStopped;

  /// No description provided for @jointShared.
  ///
  /// In fr, this message translates to:
  /// **'Compte joint partagé avec {name}'**
  String jointShared(String name);

  /// No description provided for @jointCancelled.
  ///
  /// In fr, this message translates to:
  /// **'Association annulée · rien n\'a été partagé'**
  String get jointCancelled;

  /// No description provided for @jointFailed.
  ///
  /// In fr, this message translates to:
  /// **'Association impossible'**
  String get jointFailed;

  /// No description provided for @jointScannerUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Lecteur de QR code indisponible'**
  String get jointScannerUnavailable;

  /// No description provided for @jointStopFirst.
  ///
  /// In fr, this message translates to:
  /// **'Arrêtez d\'abord le partage'**
  String get jointStopFirst;

  /// No description provided for @jointUpdate.
  ///
  /// In fr, this message translates to:
  /// **'Les deux téléphones n\'ont pas la même version de Budget. Mettez l\'application à jour sur les deux : la synchro reprendra.'**
  String get jointUpdate;

  /// No description provided for @jointQrTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mon QR code'**
  String get jointQrTitle;

  /// No description provided for @jointQrSub.
  ///
  /// In fr, this message translates to:
  /// **'Sur l\'autre téléphone : Budget › Comptes › crayon du compte › Compte joint › Partager › Scanner. Les deux doivent être sur le même Wi-Fi.'**
  String get jointQrSub;

  /// No description provided for @jointQrSemantics.
  ///
  /// In fr, this message translates to:
  /// **'QR code à scanner'**
  String get jointQrSemantics;

  /// No description provided for @jointQrWaiting.
  ///
  /// In fr, this message translates to:
  /// **'En attente de l\'autre téléphone…'**
  String get jointQrWaiting;

  /// No description provided for @jointCodeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Le même code sur les deux ?'**
  String get jointCodeTitle;

  /// No description provided for @jointCodeSub.
  ///
  /// In fr, this message translates to:
  /// **'Comparez avec l\'autre téléphone. Des codes identiques prouvent que personne ne s\'est glissé entre les deux.'**
  String get jointCodeSub;

  /// No description provided for @jointCodeNo.
  ///
  /// In fr, this message translates to:
  /// **'Codes différents'**
  String get jointCodeNo;

  /// No description provided for @jointCodeYes.
  ///
  /// In fr, this message translates to:
  /// **'C\'est le même'**
  String get jointCodeYes;

  /// No description provided for @jointFinishingTitle.
  ///
  /// In fr, this message translates to:
  /// **'Association en cours'**
  String get jointFinishingTitle;

  /// No description provided for @jointFinishingSub.
  ///
  /// In fr, this message translates to:
  /// **'Terminez sur l\'autre téléphone.'**
  String get jointFinishingSub;

  /// No description provided for @jointMergeTitle.
  ///
  /// In fr, this message translates to:
  /// **'Où mettre le compte joint ?'**
  String get jointMergeTitle;

  /// No description provided for @jointMergeSub.
  ///
  /// In fr, this message translates to:
  /// **'{name} partage « {account} ».'**
  String jointMergeSub(String name, String account);

  /// No description provided for @jointMergeSubKnown.
  ///
  /// In fr, this message translates to:
  /// **'Vous l\'avez déjà sur ce téléphone.'**
  String get jointMergeSubKnown;

  /// No description provided for @jointAccountsGroup.
  ///
  /// In fr, this message translates to:
  /// **'Compte de ce téléphone'**
  String get jointAccountsGroup;

  /// No description provided for @jointMergeWith.
  ///
  /// In fr, this message translates to:
  /// **'Réunir avec mon {name}'**
  String jointMergeWith(String name);

  /// No description provided for @jointMergeWithSub.
  ///
  /// In fr, this message translates to:
  /// **'les opérations identiques n\'en font plus qu\'une'**
  String get jointMergeWithSub;

  /// No description provided for @jointMergeNew.
  ///
  /// In fr, this message translates to:
  /// **'Créer un nouveau compte'**
  String get jointMergeNew;

  /// No description provided for @jointMergeNewSub.
  ///
  /// In fr, this message translates to:
  /// **'Mon {name} actuel reste à part, non partagé'**
  String jointMergeNewSub(String name);

  /// No description provided for @jointSumMerged.
  ///
  /// In fr, this message translates to:
  /// **'Opérations réunies (même date, même montant)'**
  String get jointSumMerged;

  /// No description provided for @jointSumReceived.
  ///
  /// In fr, this message translates to:
  /// **'Reçues de {name}'**
  String jointSumReceived(String name);

  /// No description provided for @jointSumSent.
  ///
  /// In fr, this message translates to:
  /// **'Envoyées à {name}'**
  String jointSumSent(String name);

  /// No description provided for @jointShareButton.
  ///
  /// In fr, this message translates to:
  /// **'Partager ce compte'**
  String get jointShareButton;

  /// No description provided for @jointConflictAmount.
  ///
  /// In fr, this message translates to:
  /// **'Montant différent sur les deux téléphones'**
  String get jointConflictAmount;

  /// No description provided for @jointConflictDate.
  ///
  /// In fr, this message translates to:
  /// **'Date différente sur les deux téléphones'**
  String get jointConflictDate;

  /// No description provided for @jointConflictLabel.
  ///
  /// In fr, this message translates to:
  /// **'Libellé différent sur les deux téléphones'**
  String get jointConflictLabel;

  /// No description provided for @jointConflictCategory.
  ///
  /// In fr, this message translates to:
  /// **'Catégorie différente sur les deux téléphones'**
  String get jointConflictCategory;

  /// No description provided for @jointConflictPerson.
  ///
  /// In fr, this message translates to:
  /// **'Personne différente sur les deux téléphones'**
  String get jointConflictPerson;

  /// No description provided for @jointConflictOther.
  ///
  /// In fr, this message translates to:
  /// **'Réglage différent sur les deux téléphones'**
  String get jointConflictOther;

  /// No description provided for @jointConflictDeletedThere.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{Supprimé sur l\'autre téléphone, modifié ici} other{Supprimée sur l\'autre téléphone, modifiée ici}}'**
  String jointConflictDeletedThere(String record);

  /// No description provided for @jointConflictDeletedHere.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{Supprimé ici, modifié sur l\'autre téléphone} other{Supprimée ici, modifiée sur l\'autre téléphone}}'**
  String jointConflictDeletedHere(String record);

  /// No description provided for @jointConflictAmountSub.
  ///
  /// In fr, this message translates to:
  /// **'Le montant a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictAmountSub;

  /// No description provided for @jointConflictDateSub.
  ///
  /// In fr, this message translates to:
  /// **'La date a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictDateSub;

  /// No description provided for @jointConflictLabelSub.
  ///
  /// In fr, this message translates to:
  /// **'Le libellé a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictLabelSub;

  /// No description provided for @jointConflictCategorySub.
  ///
  /// In fr, this message translates to:
  /// **'La catégorie a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictCategorySub;

  /// No description provided for @jointConflictPersonSub.
  ///
  /// In fr, this message translates to:
  /// **'La personne a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictPersonSub;

  /// No description provided for @jointConflictOtherSub.
  ///
  /// In fr, this message translates to:
  /// **'Le même réglage a changé sur les deux téléphones avant la synchro.'**
  String get jointConflictOtherSub;

  /// No description provided for @jointConflictDeletedSub.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{Supprimé sur un téléphone et modifié sur l\'autre avant la synchro.} other{Supprimée sur un téléphone et modifiée sur l\'autre avant la synchro.}}'**
  String jointConflictDeletedSub(String record);

  /// No description provided for @jointVersions.
  ///
  /// In fr, this message translates to:
  /// **'Version à garder'**
  String get jointVersions;

  /// No description provided for @jointThisPhone.
  ///
  /// In fr, this message translates to:
  /// **'Ce téléphone'**
  String get jointThisPhone;

  /// No description provided for @jointKeepIt.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{Le garder} other{La garder}}'**
  String jointKeepIt(String record);

  /// No description provided for @jointDeleteIt.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{Le supprimer} other{La supprimer}}'**
  String jointDeleteIt(String record);

  /// No description provided for @jointAtToday.
  ///
  /// In fr, this message translates to:
  /// **'à {time}'**
  String jointAtToday(String time);

  /// No description provided for @jointAtYesterday.
  ///
  /// In fr, this message translates to:
  /// **'hier à {time}'**
  String jointAtYesterday(String time);

  /// No description provided for @jointAtOn.
  ///
  /// In fr, this message translates to:
  /// **'le {date} à {time}'**
  String jointAtOn(String date, String time);

  /// No description provided for @jointChanged.
  ///
  /// In fr, this message translates to:
  /// **'modifié {when}'**
  String jointChanged(String when);

  /// No description provided for @jointChangedRecord.
  ///
  /// In fr, this message translates to:
  /// **'modifiée {when}'**
  String jointChangedRecord(String when);

  /// No description provided for @jointDeleted.
  ///
  /// In fr, this message translates to:
  /// **'{record, select, payment{supprimé {when}} other{supprimée {when}}}'**
  String jointDeleted(String record, String when);

  /// No description provided for @jointOn.
  ///
  /// In fr, this message translates to:
  /// **'Activé'**
  String get jointOn;

  /// No description provided for @jointOff.
  ///
  /// In fr, this message translates to:
  /// **'En pause'**
  String get jointOff;

  /// No description provided for @jointNone.
  ///
  /// In fr, this message translates to:
  /// **'Aucun'**
  String get jointNone;

  /// No description provided for @jointKeep.
  ///
  /// In fr, this message translates to:
  /// **'Garder cette version'**
  String get jointKeep;

  /// No description provided for @jointChoiceBoth.
  ///
  /// In fr, this message translates to:
  /// **'Le choix s\'applique aux deux téléphones.'**
  String get jointChoiceBoth;

  /// No description provided for @jointChooseFirst.
  ///
  /// In fr, this message translates to:
  /// **'Choisissez une version'**
  String get jointChooseFirst;

  /// No description provided for @jointChoiceApplied.
  ///
  /// In fr, this message translates to:
  /// **'Choix appliqué aux deux téléphones'**
  String get jointChoiceApplied;

  /// No description provided for @jointChoiceKept.
  ///
  /// In fr, this message translates to:
  /// **'Choix enregistré · il partira à la prochaine synchro'**
  String get jointChoiceKept;

  /// No description provided for @sharedLockHint.
  ///
  /// In fr, this message translates to:
  /// **'L\'autre compte de ce virement n\'est pas sur ce téléphone : le montant, la date et la suppression se changent sur l\'autre.'**
  String get sharedLockHint;

  /// No description provided for @backupRestoreSharing.
  ///
  /// In fr, this message translates to:
  /// **'La restauration arrête le partage du compte joint avec {name}. Chaque téléphone garde sa copie.'**
  String backupRestoreSharing(String name);

  /// No description provided for @homeSyncTooltip.
  ///
  /// In fr, this message translates to:
  /// **'Synchronisation'**
  String get homeSyncTooltip;

  /// No description provided for @statsTabPeople.
  ///
  /// In fr, this message translates to:
  /// **'Personnes'**
  String get statsTabPeople;

  /// No description provided for @statsFilterJointTitle.
  ///
  /// In fr, this message translates to:
  /// **'Compte joint affiché'**
  String get statsFilterJointTitle;

  /// No description provided for @statsPeopleTitle.
  ///
  /// In fr, this message translates to:
  /// **'Dépenses par personne'**
  String get statsPeopleTitle;

  /// No description provided for @statsPeopleCurrentMonth.
  ///
  /// In fr, this message translates to:
  /// **'{month} · en cours'**
  String statsPeopleCurrentMonth(String month);

  /// No description provided for @statsPeopleSpentTogether.
  ///
  /// In fr, this message translates to:
  /// **'dépensé à deux'**
  String get statsPeopleSpentTogether;

  /// No description provided for @statsPeopleUnset.
  ///
  /// In fr, this message translates to:
  /// **'À préciser'**
  String get statsPeopleUnset;

  /// No description provided for @statsPeopleAsk.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Qui a fait cette dépense ?} other{Qui a fait ces dépenses ?}}'**
  String statsPeopleAsk(int count);

  /// No description provided for @statsPeopleMore.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, one{Voir {count} autre} other{Voir les {count} autres}}'**
  String statsPeopleMore(int count);

  /// No description provided for @statsPeopleAssignSemantics.
  ///
  /// In fr, this message translates to:
  /// **'{label} : fait par {name}'**
  String statsPeopleAssignSemantics(String label, String name);

  /// No description provided for @statsPeopleAssigned.
  ///
  /// In fr, this message translates to:
  /// **'{label} · fait par {name}'**
  String statsPeopleAssigned(String label, String name);

  /// No description provided for @statsPeopleUndo.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get statsPeopleUndo;

  /// No description provided for @statsPeopleByMonth.
  ///
  /// In fr, this message translates to:
  /// **'Mois par mois'**
  String get statsPeopleByMonth;

  /// No description provided for @statsPeopleMonthSemantics.
  ///
  /// In fr, this message translates to:
  /// **'{month} : {details}'**
  String statsPeopleMonthSemantics(String month, String details);

  /// No description provided for @statsPeopleMonthHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez un mois pour voir son détail. {month} est en cours.'**
  String statsPeopleMonthHint(String month);

  /// No description provided for @statsPeopleByCategory.
  ///
  /// In fr, this message translates to:
  /// **'Par catégorie'**
  String get statsPeopleByCategory;

  /// No description provided for @statsPeopleNoCategory.
  ///
  /// In fr, this message translates to:
  /// **'Sans catégorie'**
  String get statsPeopleNoCategory;

  /// No description provided for @statsPeopleNote.
  ///
  /// In fr, this message translates to:
  /// **'D\'après « Fait par » sur chaque dépense du compte joint. Les virements ne comptent pas. Une dépense sans personne reste « À préciser » : elle n\'est jamais attribuée au hasard.'**
  String get statsPeopleNote;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
