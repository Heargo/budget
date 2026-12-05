import '../../domain/money.dart';
import '../banking/fake_bank_source.dart';
import 'demo_data.dart';

/// The simulated bank of the demo: serves the history and the balance of the
/// balance gap mockup for the current account, which it reports as linked.
class DemoBankSource extends FakeBankSource {
  DemoBankSource() : super(transactions: DemoData.bankHistory);

  /// The bank balance of the mockup: 2 064,02 €.
  static const currentBalance = Money(206402);

  @override
  Future<List<String>> linkedAccountIds() async => [
    DemoData.currentAccountId,
    DemoData.jointAccountId,
  ];

  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId ? currentBalance : null;
}
