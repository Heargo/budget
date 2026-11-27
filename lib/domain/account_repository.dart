import 'model/account.dart';
import 'money.dart';

abstract interface class AccountRepository {
  Stream<List<Account>> watchAll();

  /// Opening balance plus the sum of the account's transactions.
  Stream<Money> watchBalance(String accountId);
  Future<void> add(Account account);
  Future<void> update(Account account);
}
