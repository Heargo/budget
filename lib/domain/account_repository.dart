import 'model/account.dart';
import 'money.dart';

abstract interface class AccountRepository {
  /// In the display order chosen by the user.
  Stream<List<Account>> watchAll();

  /// Opening balance plus the sum of the account's transactions.
  Stream<Money> watchBalance(String accountId);
  Future<void> add(Account account);
  Future<void> update(Account account);

  /// Stores [ids] as the new display order, in one transaction.
  Future<void> reorder(List<String> ids);

  /// The account with [id], or null when unknown.
  Future<Account?> getById(String id);

  /// Runs [action] atomically: its reads and writes commit together.
  Future<T> inTransaction<T>(Future<T> Function() action);
}
