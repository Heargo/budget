import 'reconciliation/reconciliation.dart';

/// Persistence of the synchronisation: bank transactions, reconciliation
/// items, learned rules and the date of the last sync.
abstract interface class BankSyncRepository {
  Future<DateTime?> lastSync();

  Future<void> setLastSync(DateTime date);

  /// Stores the transactions not yet known (same account and reference) and
  /// returns how many were new.
  Future<int> importNew(List<BankTransaction> transactions);

  /// Bank transactions still waiting for a decision.
  Future<List<BankTransaction>> pending();

  /// Marks [bank] as handled (or [ignored]); it is not proposed again.
  Future<void> settle(BankTransaction bank, {bool ignored = false});

  /// Every stored bank transaction of [accountId], whatever its status.
  Future<List<BankTransaction>> known(String accountId);

  /// References of the transactions of [accountId] ignored at sync.
  Future<Set<String>> ignoredReferences(String accountId);

  Future<List<LearnedRule>> rules();

  Future<void> addRule(LearnedRule rule);

  /// Replaces the open items by [items].
  Future<void> replaceOpenItems(List<ReconciliationItem> items);

  Stream<List<ReconciliationItem>> watchOpenItems();

  /// Resolves [item] with the [decision] name.
  Future<void> closeItem(ReconciliationItem item, String decision);

  /// Ids of the entries the user declared paid in cash.
  Future<Set<String>> paidInCashEntryIds();
}
