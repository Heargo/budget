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
}
