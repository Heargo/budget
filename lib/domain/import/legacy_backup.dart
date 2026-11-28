import 'package:budget/domain/import/spreadsheet_parser.dart';

/// Thrown when bytes are not a readable backup of the legacy app.
class LegacyBackupFormatError implements Exception {
  const LegacyBackupFormatError(this.message);

  final String message;

  @override
  String toString() => 'LegacyBackupFormatError: $message';
}

class LegacyAccount {
  const LegacyAccount({
    required this.uid,
    required this.name,
    required this.colorArgb,
    required this.balance,
    required this.isSavings,
    required this.isActive,
    required this.isArchived,
    required this.icon,
  });

  final String uid;
  final String name;
  final int colorArgb;

  /// Current balance, in cents.
  final int balance;
  final bool isSavings;
  final bool isActive;
  final bool isArchived;
  final String icon;
}

class LegacyCategory {
  const LegacyCategory({
    required this.uid,
    required this.name,
    required this.isIncome,
    required this.icon,
    required this.colorArgb,
    required this.monthlyLimit,
    required this.isArchived,
  });

  final String uid;
  final String name;
  final bool isIncome;
  final String icon;
  final int colorArgb;
  final int? monthlyLimit;
  final bool isArchived;
}

class LegacyEntry {
  const LegacyEntry({
    required this.id,
    required this.date,
    required this.accountUid,
    required this.categoryUid,
    required this.amount,
    required this.comment,
  });

  final String id;
  final DateTime date;
  final String accountUid;
  final String? categoryUid;

  /// Signed, in cents.
  final int amount;
  final String comment;
}

class LegacyTransfer {
  const LegacyTransfer({
    required this.id,
    required this.date,
    required this.fromAccountUid,
    required this.toAccountUid,
    required this.fromAmount,
    required this.toAmount,
    required this.comment,
  });

  final String id;
  final DateTime date;
  final String fromAccountUid;
  final String toAccountUid;
  final int fromAmount;
  final int toAmount;
  final String comment;
}

enum LegacyPeriod { day, week, month, quarter, year }

class LegacyScheduled {
  const LegacyScheduled({
    required this.id,
    required this.label,
    required this.amount,
    required this.period,
    required this.start,
    required this.end,
    required this.enabled,
    required this.accountUid,
    required this.categoryUid,
  });

  final String id;
  final String label;

  /// Signed, in cents.
  final int amount;
  final LegacyPeriod period;
  final DateTime start;
  final DateTime? end;
  final bool enabled;
  final String? accountUid;
  final String? categoryUid;
}

class LegacyBackup {
  const LegacyBackup({
    required this.accounts,
    required this.categories,
    required this.entries,
    required this.transfers,
    required this.scheduled,
    required this.errors,
  });

  final List<LegacyAccount> accounts;
  final List<LegacyCategory> categories;
  final List<LegacyEntry> entries;
  final List<LegacyTransfer> transfers;
  final List<LegacyScheduled> scheduled;
  final List<ImportRowError> errors;
}
