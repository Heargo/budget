import 'money.dart';
import 'reconciliation/reconciliation.dart';

/// The bank, seen from the app: the boundary behind which Enable Banking sits.
abstract interface class BankSource {
  /// App accounts the bank is linked to, in the bank's order.
  Future<List<String>> linkedAccountIds();

  /// Bookings of [accountId] between [from] and [to] (days, both inclusive).
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  );

  /// The bank balance of [accountId]; null when the bank does not know it.
  Future<Money?> fetchBalance(String accountId);
}
