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
  String get todayHint => 'Today · manual entry, matched at next sync';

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
  String get deleteKeyTooltip => 'Delete';

  @override
  String accountNumberMask(String number) {
    return '•• $number';
  }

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
}
