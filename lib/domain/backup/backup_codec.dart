import 'dart:convert';

/// Everything the backup file holds, each section already in its JSON shape
/// (ADR 0007, version 1).
class BackupData {
  const BackupData({
    required this.exportedAt,
    required this.app,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.scheduledPayments,
    required this.annualHabits,
    required this.settings,
    required this.learnedRules,
    required this.bankTransactions,
    required this.reconciliationItems,
    required this.syncState,
  });

  /// ISO 8601 with its UTC offset.
  final String exportedAt;
  final String app;
  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> transactions;
  final List<Map<String, Object?>> scheduledPayments;
  final List<Map<String, Object?>> annualHabits;
  final Map<String, String> settings;
  final List<Map<String, Object?>> learnedRules;
  final List<Map<String, Object?>> bankTransactions;
  final List<Map<String, Object?>> reconciliationItems;
  final Map<String, String> syncState;
}

/// Writes [BackupData] as the indented JSON of ADR 0007.
abstract final class BackupCodec {
  static const format = 'budget-backup';
  static const version = 1;

  static String encode(BackupData data) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': format,
        'version': version,
        'exportedAt': data.exportedAt,
        'app': data.app,
        'accounts': data.accounts,
        'categories': data.categories,
        'transactions': data.transactions,
        'scheduledPayments': data.scheduledPayments,
        'annualHabits': data.annualHabits,
        'settings': data.settings,
        'learnedRules': data.learnedRules,
        'bankTransactions': data.bankTransactions,
        'reconciliationItems': data.reconciliationItems,
        'syncState': data.syncState,
      });
}
