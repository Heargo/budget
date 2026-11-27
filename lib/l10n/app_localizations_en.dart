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
}
