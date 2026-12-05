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

  /// Marks [bank] as handled (`done`); it is not proposed again.
  Future<void> settle(BankTransaction bank);

  /// Puts [bank] back among the transactions waiting for a decision.
  Future<void> reopen(BankTransaction bank);

  /// Whether [bank] is handled (`done`) rather than `pending`.
  Future<bool> isSettled(BankTransaction bank);

  /// The stored transaction with [reference], or null. Pass [accountId] when
  /// known: a reference is only unique per account.
  Future<BankTransaction?> find(String reference, {String? accountId});

  /// Removes [transactions] from the local history. Nothing is sent to the
  /// bank; a later sync imports again those it still returns.
  Future<void> delete(List<BankTransaction> transactions);

  /// Every stored bank transaction, all accounts and statuses, newest first.
  Stream<List<BankTransaction>> watchAll();

  /// Every stored bank transaction of [accountId], whatever its status.
  Future<List<BankTransaction>> known(String accountId);

  Future<List<LearnedRule>> rules();

  /// Replaces the open items by [items].
  Future<void> replaceOpenItems(List<ReconciliationItem> items);

  Stream<List<ReconciliationItem>> watchOpenItems();

  /// Resolves [item] with the [decision] name.
  Future<void> closeItem(ReconciliationItem item, String decision);
}
