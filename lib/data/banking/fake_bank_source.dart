import '../../domain/bank_source.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';

/// In-memory [BankSource] fed with recorded transactions.
class FakeBankSource implements BankSource {
  FakeBankSource({List<BankTransaction> transactions = const []})
    : _transactions = [...transactions];

  final List<BankTransaction> _transactions;

  /// Every call to [fetchTransactions], oldest first.
  final List<({String accountId, DateTime from, DateTime to})> requests = [];

  void add(BankTransaction transaction) => _transactions.add(transaction);

  @override
  Future<List<String>> linkedAccountIds() async => const [];

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async {
    requests.add((accountId: accountId, from: from, to: to));
    final first = _day(from);
    final last = _day(to);
    return [
      for (final t in _transactions)
        if (t.accountId == accountId &&
            !_day(t.bookingDate).isBefore(first) &&
            !_day(t.bookingDate).isAfter(last))
          t,
    ];
  }

  @override
  Future<Money?> fetchBalance(String accountId) async => null;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
}
