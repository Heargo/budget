// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Budget';

  @override
  String get monthSpendingTitle => 'Monthly spending';

  @override
  String get navHome => 'Home';

  @override
  String get navStats => 'Statistics';

  @override
  String get navAdd => 'Add a transaction';

  @override
  String get navAccounts => 'Accounts';

  @override
  String get navSync => 'Sync';

  @override
  String navTabSemantics(String name) {
    return '$name, tab';
  }

  @override
  String get statsTitle => 'Statistics';

  @override
  String get accountsTitle => 'My accounts';

  @override
  String get syncTitle => 'Reconciliation';

  @override
  String get newTransactionTitle => 'New transaction';

  @override
  String get closeTooltip => 'Close';

  @override
  String get segmentExpense => 'Expense';

  @override
  String get segmentIncome => 'Income';

  @override
  String get segmentTransfer => 'Transfer';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get categoryOfExpense => 'Expense category';

  @override
  String get categoryOfIncome => 'Income category';

  @override
  String get newCategoryButton => '+ New';

  @override
  String get optionAccount => 'Account';

  @override
  String get optionFrom => 'From';

  @override
  String get optionTo => 'To';

  @override
  String get optionRepeat => 'Repeat';

  @override
  String get repeatOnce => 'Only once';

  @override
  String get editTransactionTitle => 'Edit transaction';

  @override
  String get deleteConfirmTitle => 'Delete this transaction?';

  @override
  String get fixedByBankHint => 'Amount is set by the bank';

  @override
  String get transferNeedsTwoAccounts =>
      'A transfer needs two different accounts';

  @override
  String get transactionLocked => 'This transaction cannot be changed';

  @override
  String get saveButton => 'Save';

  @override
  String get chooseAccountTitle => 'Choose an account';

  @override
  String get amountRequired => 'Enter an amount';

  @override
  String get transactionSaved => 'Transaction saved';

  @override
  String get transferLabel => 'Transfer';

  @override
  String accountNumberMask(String number) {
    return '•• $number';
  }

  @override
  String get editCategoryTitle => 'Edit category';

  @override
  String get archiveCategoryButton => 'Archive';

  @override
  String get categoryTypeLocked =>
      'The type of a category that has operations cannot be changed';

  @override
  String get newCategoryTitle => 'New category';

  @override
  String get nameLabel => 'Name';

  @override
  String get iconSection => 'Icon';

  @override
  String get colorSection => 'Colour';

  @override
  String get customColorTooltip => 'Custom colour';

  @override
  String get colorCodeLabel => 'Colour code';

  @override
  String get okButton => 'OK';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get monthlyBudgetLabel => 'Monthly budget';

  @override
  String get perMonthSuffix => '€ / month';

  @override
  String get createCategoryButton => 'Create category';

  @override
  String get categoryNameRequired => 'Give the category a name';

  @override
  String get categoryIcon_courses => 'Groceries';

  @override
  String get categoryIcon_restaurant => 'Restaurant';

  @override
  String get categoryIcon_transport => 'Transport';

  @override
  String get categoryIcon_maison => 'Home';

  @override
  String get categoryIcon_vacances => 'Holidays';

  @override
  String get categoryIcon_voyage => 'Travel';

  @override
  String get categoryIcon_cadeau => 'Gift';

  @override
  String get categoryIcon_vetements => 'Clothes';

  @override
  String get categoryIcon_energie => 'Energy';

  @override
  String get categoryIcon_education => 'Education';

  @override
  String get categoryIcon_travail => 'Work';

  @override
  String get categoryIcon_loisirs => 'Leisure';

  @override
  String colorTooltip(int n) {
    return 'Colour $n';
  }

  @override
  String get repeatWeekly => 'Every week';

  @override
  String get repeatBiweekly => 'Every 2 weeks';

  @override
  String get repeatMonthly => 'Every month';

  @override
  String get repeatQuarterly => 'Every quarter';

  @override
  String get repeatSemiannual => 'Every 6 months';

  @override
  String get repeatYearly => 'Every year';

  @override
  String get repeatDaily => 'Every day';

  @override
  String get repeatCustomChoice => 'Every X days…';

  @override
  String get repeatEveryLabel => 'Every';

  @override
  String repeatEveryN(int n, String unit) {
    return 'Every $n $unit';
  }

  @override
  String get unitDays => 'days';

  @override
  String get unitWeeks => 'weeks';

  @override
  String get unitMonths => 'months';

  @override
  String get repeatEndLabel => 'End';

  @override
  String get repeatEndNever => 'Never';

  @override
  String get repeatEndOnDate => 'On a date';

  @override
  String get repeatEndAfterCount => 'After N times';

  @override
  String get repeatMinusTooltip => 'Less';

  @override
  String get repeatPlusTooltip => 'More';

  @override
  String get repeatMonthEarlierTooltip => 'One month earlier';

  @override
  String get repeatMonthLaterTooltip => 'One month later';

  @override
  String get repeatFewerTooltip => 'One fewer';

  @override
  String get repeatMoreTooltip => 'One more';

  @override
  String repeatSummaryCount(String base, int n, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n times',
      one: '1 time',
    );
    return '$base · $_temp0, last on $date';
  }

  @override
  String repeatSummaryUntil(String base, String date, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n times',
      one: '1 time',
    );
    return '$base · until $date ($_temp0)';
  }

  @override
  String repeatNextDates(String dates) {
    return 'Next: $dates';
  }

  @override
  String get validateButton => 'Confirm';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsPaletteTitle => 'Palette';

  @override
  String get settingsPaletteName_pastel => 'Pastel';

  @override
  String get settingsPaletteName_ocean => 'Ocean';

  @override
  String get settingsPaletteName_sunset => 'Sunset';

  @override
  String get settingsPaletteName_sage => 'Sage';

  @override
  String get settingsCategoriesTitle => 'Categories';

  @override
  String get settingsAddCategory => '+ Add';

  @override
  String get settingsSyncTitle => 'Sync';

  @override
  String get settingsSyncOnLaunch => 'Sync on launch';

  @override
  String get settingsBiometricLock => 'Biometric lock';

  @override
  String get settingsBankAccess => 'Bank access';

  @override
  String get settingsNotConfigured => 'Not configured';

  @override
  String settingsExpensesGroup(int count) {
    return 'Expenses · $count';
  }

  @override
  String settingsIncomeGroup(int count) {
    return 'Income · $count';
  }

  @override
  String get allAccountsPill => 'All accounts';

  @override
  String spentInMonth(String month) {
    return 'Spent in $month';
  }

  @override
  String ofBudget(String amount) {
    return 'of $amount budget';
  }

  @override
  String get byCategoryTitle => 'By category';

  @override
  String get seeAll => 'See all';

  @override
  String percentOfBudget(int percent) {
    return '$percent% of budget';
  }

  @override
  String get upcomingTitle => 'Coming up this month';

  @override
  String get directDebit => 'Direct debit';

  @override
  String get latestOperationsTitle => 'Latest operations';

  @override
  String get sourceManual => 'Manual';

  @override
  String get backTooltip => 'Back';

  @override
  String get transferButton => 'Transfer';

  @override
  String accountsTotal(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Total across $n accounts',
      one: 'Total across $n account',
    );
    return '$_temp0';
  }

  @override
  String get syncOkPill => 'Sync OK';

  @override
  String get addAccountButton => 'Add an account';

  @override
  String get newAccountTitle => 'New account';

  @override
  String get editAccountTitle => 'Edit account';

  @override
  String get editAccountTooltip => 'Edit';

  @override
  String get shortNameLabel => 'Short name';

  @override
  String get accountDigitsLabel => 'Last 4 digits';

  @override
  String get euroSuffix => '€';

  @override
  String get invalidAmount => 'Invalid amount';

  @override
  String get currentBalanceLabel => 'Current balance';

  @override
  String get accountKindJoint => 'Joint';

  @override
  String get accountKindSavings => 'Savings';

  @override
  String get accountNameRequired => 'Enter a name';

  @override
  String scheduledTitle(String account) {
    return 'Scheduled · $account';
  }

  @override
  String get scheduledAddButton => '+ Add a scheduled payment';

  @override
  String get scheduledKindBill => 'Direct debit';

  @override
  String get scheduledKindIncome => 'Income';

  @override
  String get scheduledKindTransfer => 'Scheduled transfer';

  @override
  String get scheduledKindSubscription => 'Subscription';

  @override
  String scheduledTypeFrequency(String type, String frequency) {
    return '$type · $frequency';
  }

  @override
  String get scheduledDeleteTitle => 'Delete this scheduled payment?';

  @override
  String get scheduledDeleteMessage => 'Transactions already created are kept.';

  @override
  String get deleteButton => 'Delete';

  @override
  String get scheduledFreqDaily => 'every day';

  @override
  String get scheduledFreqWeekly => 'every week';

  @override
  String get scheduledFreqBiweekly => 'every 2 weeks';

  @override
  String get scheduledFreqMonthly => 'every month';

  @override
  String get scheduledFreqQuarterly => 'every quarter';

  @override
  String get scheduledFreqSemiannual => 'every 6 months';

  @override
  String get scheduledFreqYearly => 'every year';

  @override
  String scheduledFreqEveryN(int n, String unit) {
    return 'every $n $unit';
  }

  @override
  String balanceTitle(String account) {
    return 'Forecast balance · $account';
  }

  @override
  String get homeForecastDetail => '30 days · details';

  @override
  String get balanceDays30 => '30 days';

  @override
  String get balanceLegendBalance => 'Forecast balance';

  @override
  String get balanceLegendIncome => 'Income';

  @override
  String get balanceLegendDebit => 'Direct debit';

  @override
  String get balanceLegendLow => 'Low point';

  @override
  String get balanceAxisToday => 'today';

  @override
  String get balanceIn30 => 'In 30 days';

  @override
  String balanceLow(String date) {
    return 'Low point · $date';
  }

  @override
  String balanceIncludeVariable(String amount) {
    return 'Include estimated variable spending ($amount/day)';
  }

  @override
  String habitSeen(String years) {
    return 'Yearly habit · seen in $years';
  }

  @override
  String habitYearsAnd(String head, String last) {
    return '$head and $last';
  }

  @override
  String get statsTabEvolution => 'Evolution';

  @override
  String get statsCumulativeTitle => 'Cumulative spending';

  @override
  String get statsLegendThisMonth => 'This month';

  @override
  String get statsLegendProjection => 'Projection';

  @override
  String get statsLegendAverage => '3-mo. avg.';

  @override
  String get statsLegendBudget => 'Budget';

  @override
  String statsForecastPlanned(String amount) {
    return '→ $amount forecast';
  }

  @override
  String get statsVsAverage => 'vs 3-month average';

  @override
  String statsVsMonth(String month) {
    return 'vs $month';
  }

  @override
  String get statsDailySubtitle => 'Last 7 days';

  @override
  String statsVsPreviousMonth(String percent, String month) {
    return '$percent vs $month';
  }

  @override
  String get statsSeasonHabitsNote =>
      'Detected automatically when a similar expense comes back at the same time two years in a row. When on, they are added to the month\'s forecast and to the accounts\' forecast balance. A deleted habit disappears from the lists and does not come back; its spending then counts as variable spending.';

  @override
  String get statsSeasonNoHabits => 'No habit detected yet';

  @override
  String statsNextMonthForecast(String month) {
    return '$month forecast';
  }

  @override
  String get statsDailyTitle => 'Spending per day';

  @override
  String statsDayBarLabel(String day, String amount) {
    return '$day: $amount';
  }

  @override
  String get statsTabCategories => 'Categories';

  @override
  String get statsCategoriesTitle => 'Spending breakdown';

  @override
  String get statsCategoriesSpent => 'spent';

  @override
  String get statsNoBudget => 'No budget';

  @override
  String statsBudgetLeft(String budget, String left) {
    return 'Budget $budget · $left left';
  }

  @override
  String get statsTabSeason => 'Season';

  @override
  String statsSeasonTitle(String years) {
    return 'Seasonality · $years';
  }

  @override
  String get statsSeasonHabitsTitle => 'Detected yearly habits';

  @override
  String statsSeasonEstimate(String amount) {
    return '~$amount';
  }

  @override
  String statsSeasonWindow(String start, String end, String month) {
    return '$month $start–$end';
  }

  @override
  String statsSeasonYear(String year, String amount) {
    return '$year: $amount';
  }

  @override
  String statsSeasonHabitToggle(String habit) {
    return 'Count $habit in the forecast';
  }

  @override
  String statsSeasonMoreHabits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count other habits',
      one: '$count other habit',
    );
    return '$_temp0';
  }

  @override
  String get statsTabTrend => 'Trend';

  @override
  String get statsTabSavings => 'Savings';

  @override
  String get statsFilterAccountsTitle => 'Accounts shown';

  @override
  String get statsFilterSavingsTitle => 'Savings based on';

  @override
  String get statsFilterAllSub => 'All accounts combined';

  @override
  String get statsFilterSavingsAllSub =>
      'Income − expenses, whatever the account';

  @override
  String get statsFilterSavingsSavingsSub =>
      'Only what was paid into your savings accounts';

  @override
  String statsFilterBalance(String amount) {
    return 'Balance $amount';
  }

  @override
  String statsFilterSemantics(String title, String choice) {
    return '$title: $choice. Change';
  }

  @override
  String get statsSavingsModeSavings => 'Savings accounts';

  @override
  String get statsSavingsUnitMonth => 'By month';

  @override
  String get statsSavingsUnitYear => 'By year';

  @override
  String get statsSavingsTitleAll => 'Savings: income − expenses';

  @override
  String get statsSavingsTitleSavings => 'Set aside in savings';

  @override
  String get statsSavingsSubAll =>
      'All accounts · transfers between your accounts excluded';

  @override
  String statsSavingsSubSavings(String accounts) {
    return 'Balance of $accounts: deposits − withdrawals + interest';
  }

  @override
  String statsSavingsDetailMonthNow(String period) {
    return '$period · in progress';
  }

  @override
  String statsSavingsDetailYearNow(String period, String month) {
    return '$period · through end of $month';
  }

  @override
  String get statsSavingsIncome => 'Income';

  @override
  String get statsSavingsExpenses => 'Expenses';

  @override
  String get statsSavingsSaved => 'Savings';

  @override
  String get statsSavingsDeposits => 'Deposits';

  @override
  String get statsSavingsWithdrawals => 'Withdrawals';

  @override
  String get statsSavingsInterest => 'Interest';

  @override
  String get statsSavingsVariation => 'Change';

  @override
  String get statsSavingsTotalMonths => 'Total 12 months';

  @override
  String statsSavingsTotalSince(String year) {
    return 'Total since $year';
  }

  @override
  String get statsSavingsAverageMonth => 'Average per month';

  @override
  String get statsSavingsAverageYear => 'Average per year';

  @override
  String get statsSavingsRateAll => 'Savings rate';

  @override
  String get statsSavingsRateSavings => 'Share of income';

  @override
  String get statsSavingsLegendSetAside => 'Set aside';

  @override
  String get statsSavingsLegendOverspent => 'Spent more than earned';

  @override
  String get statsSavingsLegendWithdrawn => 'Withdrawn';

  @override
  String get statsSavingsLegendCurrent => 'In progress';

  @override
  String get statsSavingsExplainTitle => 'How is this calculated?';

  @override
  String get statsSavingsExplainAll =>
      'All accounts: whatever is left at the end of the period, whichever account. A negative saving is a month when you spent more than your income.';

  @override
  String get statsSavingsExplainSavings =>
      'Savings accounts: what was really set aside. Set an account\'s type to Savings from Accounts › Edit.';

  @override
  String get statsSavingsEmptyTitle => 'No savings account';

  @override
  String get statsSavingsEmptyBody =>
      'Set the type of your savings book or savings account to Savings to see what you set aside each month.';

  @override
  String get statsSavingsOpenAccounts => 'Open Accounts';

  @override
  String statsSavingsBar(String period, String value) {
    return '$period: $value';
  }

  @override
  String get statsTrendTitle => 'Last 6 months';

  @override
  String get statsSeasonForecastMonths => 'Forecast months';

  @override
  String get statsSeasonOtherMonths => 'Other months';

  @override
  String statsSeasonAverageMonth(String value) {
    return 'Average month (×$value)';
  }

  @override
  String get statsSeasonExplain =>
      'Coefficient = the month\'s spending relative to an average month. Numbers are shown for the forecast months and the marked gaps.';

  @override
  String get statsSeasonNoHistory =>
      'Not enough history yet to compute seasonality.';

  @override
  String statsTrendRange(String start, String end) {
    return '$start → $end';
  }

  @override
  String get statsTrendActual => 'Actual';

  @override
  String statsTrendForecastUntil(String month) {
    return 'Forecast until end of $month';
  }

  @override
  String get statsTrendNoValue => '—';

  @override
  String get statsTrendNoHistory => 'Not enough history yet to show the trend.';

  @override
  String get statsTrendBudget => 'Budget';

  @override
  String get statsEvolutionHelp =>
      'Touch the chart to read a day, a legend line to isolate its curve.';

  @override
  String statsEvolutionTipToday(String date) {
    return '$date · today';
  }

  @override
  String statsEvolutionTipForecast(String date) {
    return '$date · forecast';
  }

  @override
  String statsEvolutionSummary(
    String month,
    String spent,
    int day,
    String forecast,
  ) {
    return 'Cumulative spending for $month: $spent on day $day, $forecast forecast';
  }

  @override
  String statsEvolutionSummaryAverage(String amount) {
    return '3-month average $amount';
  }

  @override
  String statsCategoriesTooltip(String category, String amount, String share) {
    return '$category · $amount · $share%';
  }

  @override
  String get statsTrendForecastTitle => 'How is the forecast calculated?';

  @override
  String get statsTrendForecastBody =>
      'Spending so far + daily average of variable spending (last 3 months) × days left × the month\'s seasonal coefficient (same months of previous years) + detected yearly habits + scheduled debits and transfers.';

  @override
  String syncPillOpen(int count) {
    return '$count to review';
  }

  @override
  String get syncPillDone => 'All up to date';

  @override
  String syncHeaderTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count accounts',
      one: '$count account',
    );
    return 'Open banking · $_temp0';
  }

  @override
  String syncAutoLine(String date) {
    return 'Auto every day at 06:00 and on launch if > 24 h · access valid until $date';
  }

  @override
  String syncLastSyncToday(String time) {
    return 'Last sync today $time';
  }

  @override
  String syncLastSyncOn(String date, String time) {
    return 'Last sync $date $time';
  }

  @override
  String get syncNever => 'Never synced';

  @override
  String get syncCounterAuto => 'Auto-matched';

  @override
  String get syncCounterRules => 'Rules';

  @override
  String get syncNow => 'Sync now';

  @override
  String get syncRunning => 'Syncing…';

  @override
  String get syncBank => 'BANK';

  @override
  String get syncEntry => 'ENTRY';

  @override
  String get syncRulesTitle => 'Learned rules';

  @override
  String get syncRulesEmpty => 'No rules yet';

  @override
  String get settingsDataTitle => 'Data';

  @override
  String get settingsExportBackup => 'Export a backup';

  @override
  String get settingsRestoreBackup => 'Restore a backup';

  @override
  String get settingsImportSpreadsheet => 'Import from another app';

  @override
  String get backupExportTitle => 'Export a backup';

  @override
  String get backupCountAccounts => 'Accounts';

  @override
  String get backupCountCategories => 'Categories';

  @override
  String get backupCountTransactions => 'Transactions';

  @override
  String get backupCountScheduled => 'Scheduled payments';

  @override
  String get backupCountRules => 'Learned rules';

  @override
  String get backupNoSecrets => 'Without the bank secrets';

  @override
  String get backupSave => 'Save the file';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupRestoreTitle => 'Restore a backup';

  @override
  String backupRestoreExportedAt(String date) {
    return 'Exported on $date';
  }

  @override
  String backupRestoreWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations',
      one: '$count operation',
    );
    return 'Replaces the current data ($_temp0)';
  }

  @override
  String get backupRestoreAction => 'Restore';

  @override
  String get backupRestored => 'Backup restored';

  @override
  String get backupRestoreUnreadable => 'This file could not be read';

  @override
  String get backupErrorNotABackup => 'This file is not a backup';

  @override
  String get backupErrorUnreadable => 'Unreadable backup version';

  @override
  String get backupErrorNewer => 'Backup from a newer version of the app';

  @override
  String backupErrorInvalid(String field, String section) {
    return 'Invalid backup: bad “$field” in $section';
  }

  @override
  String backupErrorDup(String id, String section) {
    return 'Invalid backup: duplicate id “$id” in $section';
  }

  @override
  String backupErrorMissingAccount(String id) {
    return 'Invalid backup: account “$id” not found';
  }

  @override
  String backupErrorMissingCategory(String id) {
    return 'Invalid backup: category “$id” not found';
  }

  @override
  String backupErrorTransfer(String id) {
    return 'Invalid backup: transfer “$id” is incomplete';
  }

  @override
  String backupErrorDate(String value) {
    return 'Invalid backup: bad date “$value”';
  }

  @override
  String get sourceImported => 'Imported';

  @override
  String get sourceAdjustment => 'Adjustment';

  @override
  String get importTitle => 'Import from another app';

  @override
  String importSummary(int expenses, int incomes, int transfers) {
    String _temp0 = intl.Intl.pluralLogic(
      expenses,
      locale: localeName,
      other: '$expenses expenses',
      one: '1 expense',
    );
    String _temp1 = intl.Intl.pluralLogic(
      incomes,
      locale: localeName,
      other: '$incomes incomes',
      one: '1 income',
    );
    String _temp2 = intl.Intl.pluralLogic(
      transfers,
      locale: localeName,
      other: '$transfers transfers',
      one: '1 transfer',
    );
    return '$_temp0 · $_temp1 · $_temp2';
  }

  @override
  String importPeriod(String from, String to) {
    return 'From $from to $to';
  }

  @override
  String get importAccountsTitle => 'Accounts';

  @override
  String get importCategoriesTitle => 'Categories';

  @override
  String get importNewAccount => 'New account';

  @override
  String get importNewCategory => 'New category';

  @override
  String importSkipEntered(int count) {
    return 'Skip operations already entered ($count)';
  }

  @override
  String importRejected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count rejected rows',
      one: '1 rejected row',
    );
    return '$_temp0';
  }

  @override
  String get importReasonDate => 'invalid date';

  @override
  String get importReasonAmount => 'invalid amount';

  @override
  String get importReasonPositive => 'the amount must be positive';

  @override
  String importReasonMissing(String field) {
    return '$field missing';
  }

  @override
  String importReasonCurrency(String currency) {
    return 'unsupported currency ($currency)';
  }

  @override
  String importAction(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count operations',
      one: 'Import 1 operation',
      zero: '0 operations to import',
    );
    return '$_temp0';
  }

  @override
  String importDone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations imported',
      one: '1 operation imported',
    );
    return '$_temp0';
  }

  @override
  String get importUnreadable => 'File not recognised';

  @override
  String importScheduled(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regular payments',
      one: '1 regular payment',
    );
    return '$_temp0';
  }

  @override
  String importUncategorized(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations without category',
      one: '1 operation without category',
    );
    return '$_temp0';
  }

  @override
  String importAlreadyImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count already imported',
      one: '1 already imported',
    );
    return '$_temp0';
  }

  @override
  String importBalanceGap(String legacy, String after) {
    return 'Old app: $legacy · here after the import: $after';
  }

  @override
  String get importAdjustOpening => 'Adjust the opening balance';

  @override
  String get importIncludeDisabled => 'Import disabled payments';

  @override
  String get categoryGroup_quotidien => 'Daily';

  @override
  String get categoryIcon_cafe => 'Coffee';

  @override
  String get categoryIcon_bar => 'Bar';

  @override
  String get categoryIcon_boulangerie => 'Bakery';

  @override
  String get categoryIcon_tabac => 'Tobacco';

  @override
  String get categoryGroup_maison => 'Home';

  @override
  String get categoryIcon_loyer => 'Rent';

  @override
  String get categoryIcon_eau => 'Water';

  @override
  String get categoryIcon_internet => 'Internet';

  @override
  String get categoryIcon_telephone => 'Phone';

  @override
  String get categoryIcon_meubles => 'Furniture';

  @override
  String get categoryIcon_bricolage => 'DIY';

  @override
  String get categoryIcon_jardin => 'Garden';

  @override
  String get categoryIcon_menage => 'Cleaning';

  @override
  String get categoryGroup_transport => 'Transport';

  @override
  String get categoryIcon_voiture => 'Car';

  @override
  String get categoryIcon_carburant => 'Fuel';

  @override
  String get categoryIcon_parking => 'Parking';

  @override
  String get categoryIcon_train => 'Train';

  @override
  String get categoryIcon_bus => 'Bus';

  @override
  String get categoryIcon_velo => 'Bike';

  @override
  String get categoryIcon_avion => 'Plane';

  @override
  String get categoryIcon_taxi => 'Taxi';

  @override
  String get categoryGroup_sante => 'Health and care';

  @override
  String get categoryIcon_sante => 'Health';

  @override
  String get categoryIcon_pharmacie => 'Pharmacy';

  @override
  String get categoryIcon_sport => 'Sport';

  @override
  String get categoryIcon_beaute => 'Beauty';

  @override
  String get categoryIcon_coiffeur => 'Hairdresser';

  @override
  String get categoryGroup_loisirs => 'Leisure';

  @override
  String get categoryIcon_cinema => 'Cinema';

  @override
  String get categoryIcon_musique => 'Music';

  @override
  String get categoryIcon_jeux => 'Games';

  @override
  String get categoryIcon_livres => 'Books';

  @override
  String get categoryIcon_sorties => 'Going out';

  @override
  String get categoryGroup_famille => 'Family and friends';

  @override
  String get categoryIcon_famille => 'Family';

  @override
  String get categoryIcon_enfants => 'Children';

  @override
  String get categoryIcon_bebe => 'Baby';

  @override
  String get categoryIcon_animaux => 'Pets';

  @override
  String get categoryIcon_amis => 'Friends';

  @override
  String get categoryIcon_anniversaire => 'Birthday';

  @override
  String get categoryGroup_argent => 'Money';

  @override
  String get categoryIcon_salaire => 'Salary';

  @override
  String get categoryIcon_banque => 'Bank';

  @override
  String get categoryIcon_epargne => 'Savings';

  @override
  String get categoryIcon_investissement => 'Investment';

  @override
  String get categoryIcon_impots => 'Taxes';

  @override
  String get categoryIcon_assurance => 'Insurance';

  @override
  String get categoryIcon_remboursement => 'Refund';

  @override
  String get categoryIcon_dons => 'Donations';

  @override
  String get categoryIcon_abonnements => 'Subscriptions';

  @override
  String get categoryIcon_frais => 'Fees';

  @override
  String get categoryGroup_divers => 'Other';

  @override
  String get categoryIcon_electronique => 'Electronics';

  @override
  String get categoryIcon_autre => 'Other';

  @override
  String get operationsTitle => 'Operations';

  @override
  String get operationsEmpty => 'No operations';

  @override
  String get operationsSearchHint => 'Search operations';

  @override
  String get operationsTypeAll => 'All';

  @override
  String get operationsTypeExpenses => 'Expenses';

  @override
  String get operationsTypeIncome => 'Income';

  @override
  String get operationsTypeTransfers => 'Transfers';

  @override
  String get operationsTotalLabel => 'Expenses shown';

  @override
  String get deleteBankWarning =>
      'This operation is on your bank statement. The sync will not recreate it and the account balance will be off.';

  @override
  String get bankLinkedTitle => 'Linked to the bank';

  @override
  String get bankStatusPending => 'Waiting for the bank';

  @override
  String get bankStatusAbsent => 'Not found at the bank';

  @override
  String get operationsLegend =>
      'Tap an operation to edit it, swipe it left to delete it. On the right: chain = linked to the bank, clock = waiting for the bank (5 days or less), red broken chain = not found at the bank.';

  @override
  String get bankCardSubtitleBank => 'Created from the bank statement';

  @override
  String get bankCardSubtitleMatched =>
      'Your entry is linked to this transaction';

  @override
  String get bankCardBlock => 'Bank';

  @override
  String bankCardBooked(String date) {
    return 'Booked by the bank $date';
  }

  @override
  String bankCardDelay(String days) {
    return '($days d)';
  }

  @override
  String bankCardRef(String reference) {
    return 'Ref. $reference';
  }

  @override
  String get bankCardNote =>
      'The amount comes from the statement: the bank is right. The date stays yours, the bank often books operations late.';

  @override
  String get editAnywayButton => 'Edit anyway';

  @override
  String get editAnywayTitle => 'Edit a validated operation?';

  @override
  String get editAnywayBody =>
      'This operation is on your bank statement. If you change the amount, the account balance will no longer match the bank.';

  @override
  String get operationsSeeAll => 'View all';

  @override
  String get scheduledSeeAll => 'See all';

  @override
  String get scheduledGroupActive => 'Active';

  @override
  String get scheduledGroupPaused => 'Paused';

  @override
  String get scheduledGroupEnded => 'Ended';

  @override
  String get scheduledAllAccounts => 'All';

  @override
  String get editScheduledTitle => 'Edit scheduled payment';

  @override
  String get scheduledSwitchTooltip => 'Pause';

  @override
  String get scheduledListTitle => 'Scheduled payments';

  @override
  String get scheduledFreqOnce => 'once';

  @override
  String get scheduleButton => 'Schedule';

  @override
  String get dateTomorrow => 'Tomorrow';

  @override
  String scheduledSaved(String date) {
    return 'Scheduled for $date';
  }

  @override
  String operationsUpcoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count upcoming operations',
      one: '1 upcoming operation',
    );
    return '$_temp0';
  }

  @override
  String get habitDelete => 'Delete habit';

  @override
  String get habitDeleteTitle => 'Delete this habit?';

  @override
  String get habitDeleted => 'Habit deleted';

  @override
  String habitDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count deleted habits',
      one: '$count deleted habit',
    );
    return '$_temp0';
  }

  @override
  String get habitRestore => 'Restore';

  @override
  String get habitDeletedSheetTitle => 'Deleted habits';

  @override
  String get habitUndo => 'Undo';

  @override
  String get settingsAccountsTitle => 'Accounts and budget';

  @override
  String get settingsDefaultAccount => 'Default account';

  @override
  String get settingsHomeFilter => 'Open home on';

  @override
  String get settingsHomeFilterAll => 'All accounts';

  @override
  String get settingsHomeFilterDefault => 'Default account';

  @override
  String get budgetTitle => 'Monthly budget';

  @override
  String get budgetOpenTooltip => 'Open the budget allocation';

  @override
  String get settingsBudget => 'Monthly budget';

  @override
  String settingsBudgetSummary(String total, String status) {
    return '$total / month · $status';
  }

  @override
  String get accountsBudgetButton => 'Budget';

  @override
  String get budgetAccountsTotalLabel => 'Account budget';

  @override
  String budgetUnallocated(String amount) {
    return '$amount unallocated';
  }

  @override
  String get budgetBalanced => 'Allocated';

  @override
  String budgetOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String budgetCategoriesLine(String amount) {
    return 'Categories $amount';
  }

  @override
  String budgetRestLine(String amount) {
    return 'Unallocated $amount';
  }

  @override
  String budgetBeyondLine(String amount) {
    return 'Beyond $amount';
  }

  @override
  String budgetSpentThisMonth(String amount) {
    return 'spent this month $amount';
  }

  @override
  String get budgetNoBudget => 'No budget';

  @override
  String budgetNoBudgetSpent(String amount) {
    return 'No budget · spent $amount';
  }

  @override
  String budgetShareSpent(int share, String spent) {
    return '$share% of total · spent $spent';
  }

  @override
  String get budgetNote =>
      'Categories are shared by all accounts: their total is compared with the sum of the account budgets. An overrun is flagged, not blocked.';

  @override
  String budgetDecTooltip(String amount) {
    return 'Minus $amount';
  }

  @override
  String budgetIncTooltip(String amount) {
    return 'Plus $amount';
  }

  @override
  String get budgetAccountsSection => 'Accounts';

  @override
  String get budgetCategoriesSection => 'Expense categories';

  @override
  String budgetWithoutBudget(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count categories without a budget',
      one: '$count category without a budget',
    );
    return '$_temp0';
  }

  @override
  String get daySpendingTitle => 'Daily spending';

  @override
  String get weekSpendingTitle => 'Weekly spending';

  @override
  String get yearSpendingTitle => 'Yearly spending';

  @override
  String get remainingOnAccounts => 'Left across accounts';

  @override
  String remainingOnAccount(String name) {
    return 'Left on $name';
  }

  @override
  String get spentInDay => 'Spent this day';

  @override
  String get spentInWeek => 'Spent over the week';

  @override
  String get spentInYear => 'Spent over the year';

  @override
  String get periodUnitDay => 'Day';

  @override
  String get periodUnitWeek => 'Week';

  @override
  String get periodUnitMonth => 'Month';

  @override
  String get periodUnitYear => 'Year';

  @override
  String get periodBackToToday => 'Back to today';

  @override
  String get periodSheetTitle => 'Period shown';

  @override
  String get periodCurrentSub => 'Current month · forecast';

  @override
  String get periodPastSub => 'Actual';

  @override
  String get periodNote =>
      'Period budget is prorated from the monthly budget. The forecast only exists for the current month.';

  @override
  String get settingsBankConfigured => 'Access configured';

  @override
  String get settingsBankKeyInvalidated => 'Key to regenerate';

  @override
  String get settingsBankConfigure => 'Configure';

  @override
  String get settingsBankRegenerate => 'Regenerate key';

  @override
  String get bankConfigureTitle => 'Set up bank access';

  @override
  String get bankStepGenerate => '1. Generate or import the key';

  @override
  String get bankGenerateButton => 'Generate and back up';

  @override
  String get bankKeyGenerated => 'Key generated';

  @override
  String get bankImportButton => 'Import a key';

  @override
  String get bankKeyHelp =>
      'The key is created in the app, saved in a file encrypted with a passphrase, then placed in the phone\'s Keystore. You can also import a backup or a PEM key.';

  @override
  String get bankPassphraseLabel => 'Passphrase';

  @override
  String get bankPassphraseConfirmLabel => 'Confirm the passphrase';

  @override
  String get bankPassphraseSubmit => 'Confirm';

  @override
  String get bankPassphraseError =>
      'At least 12 characters, identical in both fields.';

  @override
  String get bankPassphraseCreateHelp =>
      'It encrypts the backup file. Anyone with the file and the passphrase can sign: keep them apart.';

  @override
  String get bankPassphraseOpenHelp => 'Enter the passphrase of this backup.';

  @override
  String get bankGenerateError =>
      'The key could not be created or saved. Nothing was imported.';

  @override
  String get bankImportError =>
      'Import failed: wrong passphrase, or the file is not an RSA key.';

  @override
  String get bankStepShare => '2. Share the certificate';

  @override
  String get bankShareHelp =>
      'In the Enable Banking control panel: create an application, choose to provide your own public key, import the shared certificate, confirm with \"Register\", then copy the application id.';

  @override
  String get bankShareButton => 'Share the certificate';

  @override
  String get bankStepAppId => '3. Enter the application id';

  @override
  String get bankAppIdLabel => 'Application id';

  @override
  String get bankAppIdInvalid => 'Invalid id: a UUID is expected.';

  @override
  String get bankSaveButton => 'Save';

  @override
  String get bankRegenerateTitle => 'Regenerate the key?';

  @override
  String get bankRegenerateBody =>
      'The previous Enable Banking registration will stop working: you will need to share the new certificate and enter a new application id.';

  @override
  String get bankRegenerateConfirm => 'Regenerate';

  @override
  String get settingsBankAdd => 'Add a bank';

  @override
  String get settingsBankRenew => 'Renew access';

  @override
  String settingsBankActive(String date) {
    return 'Access active · renew before $date';
  }

  @override
  String get bankAddTitle => 'Add a bank';

  @override
  String get bankSearchLabel => 'Search for a bank';

  @override
  String get bankConnectError => 'Connecting to the bank failed. Try again.';

  @override
  String get bankConnectErrorState =>
      'The bank\'s reply does not match the request: connection refused.';

  @override
  String get bankLinkTitle => 'Link accounts';

  @override
  String get bankLinkHelp =>
      'Pick the app account that matches each bank account.';

  @override
  String get bankLinkUnlinked => 'Not linked';

  @override
  String get bankLinkNewAccount => 'New account';

  @override
  String get bankLinkSave => 'Save';

  @override
  String get bankNewAccountName => 'Account name';

  @override
  String get bankNewAccountSave => 'Create account';

  @override
  String homeBankExpiry(String date) {
    return 'Bank access: renew it before $date';
  }

  @override
  String get reorderButton => 'Reorder';

  @override
  String get reorderDone => 'Done';

  @override
  String get reorderHandleTooltip => 'Move';

  @override
  String get syncKindGap => 'Balance gap';

  @override
  String get syncGapApp => 'App balance';

  @override
  String get settingsBankExpired => 'Access expired';

  @override
  String get syncErrorAuthDenied => 'Authentication refused';

  @override
  String get syncErrorExpired => 'Bank access expired';

  @override
  String get syncErrorUnavailable => 'Bank unavailable';

  @override
  String get syncErrorUnexpected => 'Unexpected error';

  @override
  String syncImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count operations imported',
      one: '$count operation imported',
    );
    return '$_temp0';
  }

  @override
  String get settingsLog => 'Log';

  @override
  String get logTitle => 'Log';

  @override
  String get logEmpty => 'The log is empty';

  @override
  String get logExport => 'Export';

  @override
  String get logClear => 'Clear';

  @override
  String get logClearTitle => 'Clear the log?';

  @override
  String get logClearConfirm => 'Clear';

  @override
  String get logLevelInfo => 'Info';

  @override
  String get logLevelWarning => 'Warning';

  @override
  String get logLevelError => 'Error';

  @override
  String get logExported => 'Log exported';

  @override
  String get labelTitle => 'Label';

  @override
  String labelHintEmpty(String name) {
    return 'optional · empty: $name';
  }

  @override
  String get labelHintSuggestions => 'suggestions: category, amount, date';

  @override
  String get labelClearTooltip => 'Clear label';

  @override
  String get labelSuggestionsSemantics => 'Suggested labels';

  @override
  String get labelFieldSemantics => 'Label';

  @override
  String get settingsAutoBackup => 'Automatic backup';

  @override
  String get autoBackupOff => 'Off';

  @override
  String get autoBackupDaily => 'Every day';

  @override
  String get autoBackupWeekly => 'Every week';

  @override
  String get autoBackupDestination => 'Folder on the phone';

  @override
  String get autoBackupChooseFolder => 'Choose a folder';

  @override
  String get autoBackupNow => 'Back up now';

  @override
  String get autoBackupNotice =>
      'Holds your operations, without the bank secrets. The last 10 are kept.';

  @override
  String autoBackupLastToday(String time) {
    return 'last today $time';
  }

  @override
  String autoBackupLastOn(String date, String time) {
    return 'last $date $time';
  }

  @override
  String get autoBackupNever => 'no backup yet';

  @override
  String autoBackupLastFailure(String reason) {
    return 'Last failure: $reason';
  }

  @override
  String get autoBackupDone => 'Backup done';

  @override
  String autoBackupFailed(String reason) {
    return 'Automatic backup failed: $reason';
  }

  @override
  String get autoBackupReasonFolderNotFound =>
      'Folder not found: choose it again';

  @override
  String get autoBackupReasonOther => 'could not write';

  @override
  String get syncActionFixGap => 'Fix the gap';

  @override
  String get gapAdjustLabel => 'Balance adjustment';

  @override
  String get associationsTitle => 'Associations';

  @override
  String associationsCardSub(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unentered bank transactions',
      one: '$count unentered bank transaction',
    );
    return '$_temp0';
  }

  @override
  String get associationsCardAllLinked => 'All bank transactions are linked';

  @override
  String associationsPillOpen(int count) {
    return '$count unentered';
  }

  @override
  String get associationsPillDone => 'All linked';

  @override
  String associationsSubtitle(String when) {
    return 'Bank history · last sync $when';
  }

  @override
  String associationsWhenToday(String time) {
    return 'today $time';
  }

  @override
  String associationsWhenOn(String date, String time) {
    return '$date $time';
  }

  @override
  String get associationsNever => 'never';

  @override
  String get associationsSearchHint => 'Search a bank label';

  @override
  String get associationsFilterAll => 'All';

  @override
  String get associationsFilterUnentered => 'Unentered';

  @override
  String get associationsFilterLinked => 'Linked';

  @override
  String associationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions · bank',
      one: '$count transaction · bank',
    );
    return '$_temp0';
  }

  @override
  String associationsLinkedCount(int linked, int total) {
    return '$linked / $total linked';
  }

  @override
  String get associationsNotEntered => 'not entered in the app';

  @override
  String get associationsNotEnteredLabel => 'Not entered in the app';

  @override
  String associationsLinkedTo(String label) {
    return 'Linked to “$label”';
  }

  @override
  String get associationsEmptyUnentered => 'All bank transactions are entered.';

  @override
  String get associationsEmpty => 'No transactions';

  @override
  String get associationsHelp =>
      'Tap a bank transaction to link it to an operation of the app. A linked operation keeps its date; if its amount differs from the bank, the app offers to correct it.';

  @override
  String get associationsDrawerTitle => 'Bank transaction';

  @override
  String get drawerBankTag => 'BANK';

  @override
  String get drawerLinkedTag => 'LINKED';

  @override
  String drawerBankMeta(String date, String account, String reference) {
    return '$date · $account · Ref. $reference';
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
  String get drawerShiftSame => 'same day';

  @override
  String drawerShiftDays(String value) {
    return '$value d';
  }

  @override
  String get drawerUnlink => 'Unlink';

  @override
  String get drawerAuto => 'Link automatically';

  @override
  String drawerAutoSub(String label, String date, String shift, String amount) {
    return '“$label” · $date ($shift) · $amount';
  }

  @override
  String get drawerAutoElsewhere =>
      ' · already linked elsewhere: the old link will be undone';

  @override
  String get drawerAutoNone =>
      'No operation of the same amount within 3 days: pick it from the list';

  @override
  String get drawerAutoDone => 'Already linked to the most likely operation';

  @override
  String get drawerChoose => 'Choose an operation';

  @override
  String get drawerChooseSub =>
      'Every operation of the app, even those already linked';

  @override
  String get drawerAdd => 'Add as a new operation';

  @override
  String drawerAddSub(
    String category,
    String origin,
    String amount,
    String date,
  ) {
    return '$category ($origin) · $amount · $date, editable afterwards';
  }

  @override
  String drawerOriginRule(String pattern) {
    return 'rule $pattern';
  }

  @override
  String get drawerOriginFallback => 'default';

  @override
  String get drawerAddLinked =>
      'Already linked: unlink it to make a new operation';

  @override
  String get drawerNote =>
      'Automatic: same amount, at most 3 days before or after, even in the previous month; the closest in date wins.';

  @override
  String get drawerBack => 'Back to options';

  @override
  String get drawerSearchHint => 'Search an operation';

  @override
  String get drawerPickNote =>
      'A linked operation loses its old link. If the amount differs, you confirm the correction before linking.';

  @override
  String get drawerPickEmpty => 'No operation';

  @override
  String get drawerSameAmount => 'same amount';

  @override
  String drawerLinkedToBank(String label) {
    return 'linked to $label';
  }

  @override
  String get drawerLinkedHere => 'linked to this transaction';

  @override
  String get drawerMismatchTitle => 'Different amounts';

  @override
  String drawerMismatchBody(String label, String app, String bank, String gap) {
    return '“$label” is $app in the app and $bank at the bank (gap $gap). Linking will correct the app operation to $bank.';
  }

  @override
  String get drawerMismatchConfirm => 'Link and correct';

  @override
  String drawerToastLinked(String label) {
    return '“$label” linked';
  }

  @override
  String drawerToastCorrected(String amount) {
    return ' · amount corrected to $amount';
  }

  @override
  String get drawerToastReplaced => ' · old link undone';

  @override
  String drawerToastUnlinked(String label) {
    return '“$label” unlinked from the bank';
  }

  @override
  String drawerToastAdded(String label, String category) {
    return '“$label” added to $category and linked';
  }

  @override
  String get drawerUndo => 'Undo';

  @override
  String get syncCounterUnentered => 'Not entered';

  @override
  String get syncGapBankLabel => 'Bank balance';

  @override
  String get syncGapPending => 'Pending';

  @override
  String get syncGapAbsent => 'Not found';

  @override
  String get syncGapUnentered => 'Not entered';

  @override
  String syncGapPendingHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries wait for their bank transaction',
      one: '$n entry waits for its bank transaction',
    );
    return '$_temp0';
  }

  @override
  String syncGapAbsentHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entries not found at the bank',
      one: '$n entry not found at the bank',
    );
    return '$_temp0';
  }

  @override
  String syncGapUnenteredHint(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n bank transactions not entered',
      one: '$n bank transaction not entered',
    );
    return '$_temp0';
  }

  @override
  String syncGapMore(String amount) {
    return 'The app shows $amount more than the bank. Associate transactions to explain it, or correct the gap.';
  }

  @override
  String syncGapLess(String amount) {
    return 'The app shows $amount less than the bank. Associate transactions to explain it, or correct the gap.';
  }

  @override
  String get syncGapEqual => 'The app and bank balances are identical.';

  @override
  String syncGapFixed(String amount) {
    return 'Gap corrected · adjustment of $amount';
  }

  @override
  String get syncAdjustPill => 'Balance adjustment';

  @override
  String get syncAdjustTitle => 'Correct the gap?';

  @override
  String syncAdjustSub(String category, String account) {
    return '$category · $account · today';
  }

  @override
  String syncAdjustBody(String account, String balance) {
    return 'This operation will be created to align $account on the bank ($balance).';
  }

  @override
  String syncAdjustRemaining(int unentered, int absent, int pending) {
    return '$unentered not entered, $absent not found and $pending pending remain: associate them first if they explain the gap.';
  }

  @override
  String get syncAdjustConfirm => 'Create the adjustment';

  @override
  String syncAdjustToast(String amount, String category) {
    return 'Adjustment of $amount added in $category';
  }

  @override
  String get drawerMismatchBadge => 'Amount mismatch';

  @override
  String get bankDeleteButton => 'Delete from history';

  @override
  String get bankDeleteBadge => 'Bank history';

  @override
  String get bankDeleteTitle => 'Delete from history?';

  @override
  String get bankDeleteConfirm => 'Delete';

  @override
  String get bankDeleteMessage =>
      'The transaction disappears from the app\'s history, not from the bank. A later sync may bring it back if the bank still sends it.';

  @override
  String bankDeleteMessageLinked(String label) {
    return 'The transaction disappears from the app\'s history, not from the bank. “$label” is kept and unlinked. A later sync may bring it back if the bank still sends it.';
  }

  @override
  String get bankDeleteToast => 'Transaction deleted from history';

  @override
  String get bankPurgeTooltip => 'Delete history over a period';

  @override
  String get bankPurgeTitle => 'Delete history';

  @override
  String bankPurgeSubtitle(String account) {
    return 'Bank transactions kept in the app · $account';
  }

  @override
  String get bankPurgeAllAccounts => 'all accounts';

  @override
  String get bankPurgeFrom => 'From';

  @override
  String get bankPurgeTo => 'To';

  @override
  String bankPurgeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bank transactions',
      one: '$count bank transaction',
    );
    return '$_temp0';
  }

  @override
  String get bankPurgeNone => 'No transaction in this period';

  @override
  String get bankPurgeNoneHint => 'Change the dates or the account';

  @override
  String bankPurgeBreakdown(int linked, int unentered) {
    String _temp0 = intl.Intl.pluralLogic(
      linked,
      locale: localeName,
      other: '$linked linked',
      zero: 'none linked',
    );
    return '$_temp0 · $unentered not entered';
  }

  @override
  String get bankPurgeNote =>
      'The app\'s operations are never deleted: those linked to these transactions are only unlinked.';

  @override
  String bankPurgeButton(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '$count transaction',
    );
    return 'Delete $_temp0';
  }

  @override
  String bankPurgeAskTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bank transactions',
      one: '$count bank transaction',
    );
    return 'Delete $_temp0?';
  }

  @override
  String bankPurgeAskMessage(String period, int linked) {
    String _temp0 = intl.Intl.pluralLogic(
      linked,
      locale: localeName,
      other: '; $linked linked operations are kept and unlinked',
      one: '; $linked linked operation is kept and unlinked',
      zero: '',
    );
    return '$period. They disappear from the app\'s history, not from the bank$_temp0. A later sync may bring back those the bank still sends.';
  }

  @override
  String bankPurgePeriod(String from, String to, String account) {
    return '$from to $to · $account';
  }

  @override
  String bankPurgeToast(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '$count transaction',
    );
    return '$_temp0 deleted from history';
  }

  @override
  String get shiftSheetTitle => 'Next due date';

  @override
  String shiftSheetDue(String label, String date) {
    return '$label · due $date';
  }

  @override
  String get shiftScopeOne => 'This one';

  @override
  String get shiftScopeSeries => 'Whole series';

  @override
  String shiftEffectUnchanged(String date) {
    return 'Date unchanged: $date';
  }

  @override
  String shiftEffectOne(String from, String to) {
    return 'Only $from → $to';
  }

  @override
  String shiftEffectOneNoteMonthly(int day) {
    return 'The next ones stay on the $day of each month.';
  }

  @override
  String get shiftEffectOneNote => 'The next ones do not move.';

  @override
  String shiftEffectSeriesMonthly(String date, int day) {
    return 'From $date: the $day of each month';
  }

  @override
  String shiftEffectSeries(String date) {
    return 'From $date';
  }

  @override
  String get shiftEffectSeriesNote =>
      'All upcoming due dates follow the new date. Operations already created do not move.';

  @override
  String get shiftEffectLastDay =>
      'In shorter months, the due date falls on the last day of the month.';

  @override
  String shiftEffectOnce(String date) {
    return 'New due date: $date';
  }

  @override
  String shiftHintOne(String from) {
    return 'moved from $from · the next ones do not move';
  }

  @override
  String shiftHintSeries(String date) {
    return 'series moved from $date';
  }

  @override
  String shiftSavedOne(String from, String to) {
    return 'Due date of $from moved to $to · the next ones do not move';
  }

  @override
  String shiftSavedSeries(String date) {
    return 'Due dates moved from $date · forecasts updated';
  }

  @override
  String scheduledShifted(String date, String account) {
    return 'Moved · was due $date · $account';
  }

  @override
  String get settingsBankHelp => 'How do I connect my bank?';

  @override
  String get bankHelpLink => 'Step-by-step help to connect my bank';

  @override
  String get bankHelpTitle => 'Connect your bank';

  @override
  String bankHelpProgress(int done) {
    return '$done / 6 steps';
  }

  @override
  String get bankHelpComplete => 'Done';

  @override
  String get bankHelpIntro =>
      'Connecting takes six steps, partly in the app and partly in the Enable Banking Control Panel. Allow about ten minutes, once.';

  @override
  String get bankHelpDone => 'Done · next step';

  @override
  String get bankHelpStep1Title => 'Create an Enable Banking account';

  @override
  String get bankHelpStep1Where => 'On enablebanking.com';

  @override
  String get bankHelpStep1Body =>
      'Sign in with your e-mail: the account is created on first sign-in, through a link sent by e-mail. It is free for your own accounts.';

  @override
  String get bankHelpStep1Action => 'Open the Control Panel';

  @override
  String get bankHelpStep2Title => 'Generate the key in the app';

  @override
  String get bankHelpStep2Where => 'In the app';

  @override
  String get bankHelpStep2Body =>
      'Tap \"Generate and save\", pick a passphrase of at least 12 characters, then \"Share the certificate\".';

  @override
  String get bankHelpStep2Action => 'Open the setup';

  @override
  String get bankHelpStep3Title => 'Register the application';

  @override
  String get bankHelpStep3Where => 'Control Panel › API applications';

  @override
  String get bankHelpStep3Body =>
      'Create an application, fill in the fields below, then confirm with \"Register\".';

  @override
  String get bankHelpField1 => 'Environment: Production';

  @override
  String get bankHelpField2 => 'Name: whatever you like';

  @override
  String get bankHelpField3 => 'Description: shown when you give consent';

  @override
  String get bankHelpField4 =>
      'Key: provide your own public key, the certificate from step 2, not \"Generate in the browser\"';

  @override
  String get bankHelpField5 => 'Redirect URL';

  @override
  String get bankHelpField6 => 'Privacy policy';

  @override
  String get bankHelpField7 => 'Terms of use';

  @override
  String get bankHelpField8 => 'Data protection e-mail: your own';

  @override
  String get bankHelpCopy => 'Copy';

  @override
  String get bankHelpCopiedRedirect => 'Redirect URL copied';

  @override
  String get bankHelpCopiedPrivacy => 'Privacy policy URL copied';

  @override
  String get bankHelpCopiedTerms => 'Terms of use URL copied';

  @override
  String get bankHelpStep4Title => 'Activate by linking your accounts';

  @override
  String get bankHelpStep4Where => 'Control Panel › your application';

  @override
  String get bankHelpStep4Body =>
      'A production application starts \"Inactive\". Tap \"Activate by linking accounts\": it becomes \"Active\" in restricted mode, limited to the linked accounts.';

  @override
  String get bankHelpStep4Tip =>
      'This link only authorises those accounts. The app connects in step 6.';

  @override
  String get bankHelpStep5Title => 'Enter the application id';

  @override
  String get bankHelpStep5Where => 'In the app';

  @override
  String get bankHelpStep5Body =>
      'Copy the application id from the Control Panel (a 36-character UUID) and enter it in the setup sheet.';

  @override
  String get bankHelpStep5Action => 'Open the setup';

  @override
  String get bankHelpStep6Title => 'Add your bank';

  @override
  String get bankHelpStep6Where => 'In the app';

  @override
  String get bankHelpStep6Body =>
      'Tap \"Add a bank\", pick it, then match its accounts to the app\'s. Access lasts up to 180 days, depending on the bank.';

  @override
  String get bankHelpStep6Action => 'Add a bank';

  @override
  String get bankHelpFaqTitle => 'If something goes wrong';

  @override
  String get bankHelpFaq1Q => 'My bank is not in the list';

  @override
  String get bankHelpFaq1A =>
      'Search by its trade name and check the country. If it is still missing, Enable Banking does not support it yet.';

  @override
  String get bankHelpFaq2Q => 'I am stuck on the return page';

  @override
  String get bankHelpFaq2A =>
      'Tap \"Open Budget\" on that page. If nothing happens, check that the redirect URL in the Control Panel is exactly the one from step 3.';

  @override
  String get bankHelpFaq3Q => 'The key must be regenerated';

  @override
  String get bankHelpFaq3A =>
      'If the phone changed its fingerprints or code, the key becomes unusable. In Settings › Bank connection, regenerate it, then redo steps 3 to 5.';

  @override
  String get bankHelpFaq4Q => 'Access has expired';

  @override
  String get bankHelpFaq4A =>
      'Bank access lasts up to 180 days. In Settings › Bank connection, tap \"Renew\" to extend it.';

  @override
  String get bankHelpFaq5Q => 'Why a fingerprint on every sync?';

  @override
  String get bankHelpFaq5A =>
      'The key that signs requests is protected by your fingerprint or code: nobody else can sync your accounts from this phone.';

  @override
  String get bankHelpFooter =>
      'Read-only: no payment is possible. The app never sees your bank credentials.';

  @override
  String get savingsAccountTitle => 'Savings account';

  @override
  String get savingsAccountHint =>
      'What comes into this account counts as set aside in Statistics › Savings.';

  @override
  String get jointAccountTitle => 'Joint account';

  @override
  String get jointAccountHint =>
      'Each operation of this account shows who made it.';

  @override
  String get personMe => 'Me';

  @override
  String get personOther => 'The other';

  @override
  String get doneByTitle => 'Done by';

  @override
  String get doneByUnset => 'to be set';

  @override
  String doneBySemantics(String name) {
    return 'Done by $name';
  }

  @override
  String get jointShareEntry => 'Share with another phone';

  @override
  String jointSharedWith(String name) {
    return 'Shared with $name';
  }

  @override
  String jointCardUpToDate(String name) {
    return 'Shared with $name · up to date';
  }

  @override
  String jointCardOffline(String name) {
    return 'Shared with $name · offline';
  }

  @override
  String jointCardToChoose(String name, int count) {
    return 'Shared with $name · $count to choose';
  }

  @override
  String jointCardUpdate(String name) {
    return 'Shared with $name · update required';
  }

  @override
  String jointEntry(String name) {
    return '$name\'s phone';
  }

  @override
  String jointEntrySynced(String name, String time) {
    return '$name\'s phone · synced $time';
  }

  @override
  String jointEntryNotFound(String name) {
    return '$name\'s phone · not found';
  }

  @override
  String get jointStatusUpToDate => 'Up to date';

  @override
  String get jointStatusOffline => 'Offline';

  @override
  String jointStatusToChoose(int count) {
    return '$count to choose';
  }

  @override
  String get jointStatusUpdate => 'Update required';

  @override
  String get jointIntroTitle => 'The same joint account on two phones';

  @override
  String get jointIntroBody =>
      'What one of you enters shows up for the other. The phones talk to each other directly, without a server, when Budget is open on both and they are on the same Wi-Fi.';

  @override
  String get jointShowQr => 'Show my QR code';

  @override
  String get jointScan => 'Scan the other phone\'s QR code';

  @override
  String jointPhoneOf(String name) {
    return '$name\'s phone';
  }

  @override
  String jointLastSync(String when) {
    return 'Last sync $when';
  }

  @override
  String get jointNever => 'never';

  @override
  String jointWhenToday(String time) {
    return 'today $time';
  }

  @override
  String jointWhenYesterday(String time) {
    return 'yesterday $time';
  }

  @override
  String jointWhenOn(String date, String time) {
    return 'on $date at $time';
  }

  @override
  String jointNotFoundTitle(String name) {
    return '$name\'s phone not found.';
  }

  @override
  String get jointNotFoundBody =>
      'Open Budget on both phones, on the same Wi-Fi.';

  @override
  String jointWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes will be sent at the next sync.',
      one: '$count change will be sent at the next sync.',
    );
    return '$_temp0';
  }

  @override
  String get jointSyncNow => 'Sync now';

  @override
  String get jointSyncing => 'Syncing…';

  @override
  String get jointAutoNote =>
      'Automatic at launch and after each change, when Budget is open on both phones, on the same Wi-Fi.';

  @override
  String get jointToChoose => 'To choose';

  @override
  String get jointSharedTitle => 'What is shared';

  @override
  String get jointSharedBody =>
      'The operations of the joint account, who made them and their category, its scheduled payments, its balance and its budget.';

  @override
  String get jointPrivateTitle => 'What never leaves';

  @override
  String get jointPrivateBody =>
      'Your other accounts, their names and balances, your category budgets and your bank access. A transfer from a personal account arrives without saying which one.';

  @override
  String get jointStop => 'Stop sharing';

  @override
  String get jointStopTitle => 'Stop sharing?';

  @override
  String get jointStopBody =>
      'Each phone keeps its copy of the joint account, but changes no longer pass from one to the other. To start again, the phones will have to be paired again.';

  @override
  String get jointStopOk => 'Stop';

  @override
  String get jointSynced => 'Joint account up to date on both phones';

  @override
  String jointNotFoundToast(String name) {
    return '$name\'s phone not found';
  }

  @override
  String get jointStopped => 'Sharing stopped · your operations stay here';

  @override
  String jointShared(String name) {
    return 'Joint account shared with $name';
  }

  @override
  String get jointCancelled => 'Pairing cancelled · nothing was shared';

  @override
  String get jointFailed => 'Pairing failed';

  @override
  String get jointScannerUnavailable => 'QR code reader unavailable';

  @override
  String get jointStopFirst => 'Stop sharing first';

  @override
  String get jointUpdate =>
      'The two phones do not have the same version of Budget. Update the app on both: syncing will resume.';

  @override
  String get jointQrTitle => 'My QR code';

  @override
  String get jointQrSub =>
      'On the other phone: Budget › Accounts › account pencil › Joint account › Share › Scan. Both must be on the same Wi-Fi.';

  @override
  String get jointQrSemantics => 'QR code to scan';

  @override
  String get jointQrWaiting => 'Waiting for the other phone…';

  @override
  String get jointCodeTitle => 'The same code on both?';

  @override
  String get jointCodeSub =>
      'Compare with the other phone. Identical codes prove that nobody slipped in between.';

  @override
  String get jointCodeNo => 'Codes differ';

  @override
  String get jointCodeYes => 'It\'s the same';

  @override
  String get jointFinishingTitle => 'Pairing in progress';

  @override
  String get jointFinishingSub => 'Finish on the other phone.';

  @override
  String get jointMergeTitle => 'Where should the joint account go?';

  @override
  String jointMergeSub(String name, String account) {
    return '$name shares “$account”.';
  }

  @override
  String get jointMergeSubKnown => 'You already have it on this phone.';

  @override
  String get jointAccountsGroup => 'Account of this phone';

  @override
  String jointMergeWith(String name) {
    return 'Merge with my $name';
  }

  @override
  String get jointMergeWithSub => 'identical operations become one';

  @override
  String get jointMergeNew => 'Create a new account';

  @override
  String jointMergeNewSub(String name) {
    return 'My current $name stays apart, not shared';
  }

  @override
  String get jointSumMerged => 'Operations merged (same date, same amount)';

  @override
  String jointSumReceived(String name) {
    return 'Received from $name';
  }

  @override
  String jointSumSent(String name) {
    return 'Sent to $name';
  }

  @override
  String get jointShareButton => 'Share this account';

  @override
  String get jointConflictAmount => 'Different amount on the two phones';

  @override
  String get jointConflictDate => 'Different date on the two phones';

  @override
  String get jointConflictLabel => 'Different label on the two phones';

  @override
  String get jointConflictCategory => 'Different category on the two phones';

  @override
  String get jointConflictPerson => 'Different person on the two phones';

  @override
  String get jointConflictOther => 'Different setting on the two phones';

  @override
  String jointConflictDeletedThere(String record) {
    return 'Deleted on the other phone, changed here';
  }

  @override
  String jointConflictDeletedHere(String record) {
    return 'Deleted here, changed on the other phone';
  }

  @override
  String get jointConflictAmountSub =>
      'The amount changed on both phones before the sync.';

  @override
  String get jointConflictDateSub =>
      'The date changed on both phones before the sync.';

  @override
  String get jointConflictLabelSub =>
      'The label changed on both phones before the sync.';

  @override
  String get jointConflictCategorySub =>
      'The category changed on both phones before the sync.';

  @override
  String get jointConflictPersonSub =>
      'The person changed on both phones before the sync.';

  @override
  String get jointConflictOtherSub =>
      'The same setting changed on both phones before the sync.';

  @override
  String jointConflictDeletedSub(String record) {
    return 'Deleted on one phone and changed on the other before the sync.';
  }

  @override
  String get jointVersions => 'Version to keep';

  @override
  String get jointThisPhone => 'This phone';

  @override
  String jointKeepIt(String record) {
    return 'Keep it';
  }

  @override
  String jointDeleteIt(String record) {
    return 'Delete it';
  }

  @override
  String jointAtToday(String time) {
    return 'at $time';
  }

  @override
  String jointAtYesterday(String time) {
    return 'yesterday at $time';
  }

  @override
  String jointAtOn(String date, String time) {
    return 'on $date at $time';
  }

  @override
  String jointChanged(String when) {
    return 'changed $when';
  }

  @override
  String jointChangedRecord(String when) {
    return 'changed $when';
  }

  @override
  String jointDeleted(String record, String when) {
    return 'deleted $when';
  }

  @override
  String get jointOn => 'On';

  @override
  String get jointOff => 'Paused';

  @override
  String get jointNone => 'None';

  @override
  String get jointKeep => 'Keep this version';

  @override
  String get jointChoiceBoth => 'The choice applies to both phones.';

  @override
  String get jointChooseFirst => 'Choose a version';

  @override
  String get jointChoiceApplied => 'Choice applied to both phones';

  @override
  String get jointChoiceKept =>
      'Choice saved · it will be sent at the next sync';

  @override
  String get sharedLockHint =>
      'The other account of this transfer is not on this phone: the amount, the date and the deletion are changed on the other one.';

  @override
  String backupRestoreSharing(String name) {
    return 'Restoring stops sharing the joint account with $name. Each phone keeps its copy.';
  }

  @override
  String get homeSyncTooltip => 'Synchronisation';

  @override
  String get statsTabPeople => 'People';

  @override
  String get statsFilterJointTitle => 'Joint account shown';

  @override
  String get statsPeopleTitle => 'Spending by person';

  @override
  String statsPeopleCurrentMonth(String month) {
    return '$month · ongoing';
  }

  @override
  String get statsPeopleSpentTogether => 'spent together';

  @override
  String get statsPeopleUnset => 'To be set';

  @override
  String statsPeopleAsk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Who made these expenses?',
      one: 'Who made this expense?',
    );
    return '$_temp0';
  }

  @override
  String statsPeopleMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show the $count others',
      one: 'Show $count more',
    );
    return '$_temp0';
  }

  @override
  String statsPeopleAssignSemantics(String label, String name) {
    return '$label: done by $name';
  }

  @override
  String statsPeopleAssigned(String label, String name) {
    return '$label · done by $name';
  }

  @override
  String get statsPeopleUndo => 'Undo';

  @override
  String get statsPeopleByMonth => 'Month by month';

  @override
  String statsPeopleMonthSemantics(String month, String details) {
    return '$month: $details';
  }

  @override
  String statsPeopleMonthHint(String month) {
    return 'Tap a month to see its detail. $month is ongoing.';
  }

  @override
  String get statsPeopleByCategory => 'By category';

  @override
  String get statsPeopleNoCategory => 'Uncategorized';

  @override
  String get statsPeopleNote =>
      'Based on \"Done by\" on each expense of the joint account. Transfers do not count. An expense without a person stays \"To be set\": it is never assigned at random.';
}
