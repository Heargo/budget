import 'money.dart';
import 'reconciliation/reconciliation.dart';

/// The bank, seen from the app: the boundary behind which Enable Banking sits.
abstract interface class BankSource {
  /// Bookings of [accountId] between [from] and [to] (days, both inclusive).
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  );

  Future<Money> fetchBalance(String accountId);
}
