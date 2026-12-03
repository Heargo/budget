import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import '../banking/fake_bank_source.dart';
import 'demo_data.dart';

/// The simulated bank of the demo: serves the history and the balance of the
/// balance gap mockup for the current account, which it reports as linked.
class DemoBankSource extends FakeBankSource {
  DemoBankSource() : super(transactions: _history);

  /// The bank balance of the mockup: 2 064,02 €.
  static const currentBalance = Money(206402);

  static BankTransaction _tx(
    String reference,
    int day,
    int cents,
    String label,
  ) => BankTransaction(
    reference: reference,
    accountId: DemoData.currentAccountId,
    bookingDate: DateTime(2026, 11, day),
    amount: Money(cents),
    rawLabel: label,
  );

  // Days of November 2026 (day -3 is 28 October), as in the mockup.
  static final _history = [
    _tx('b1', 1, 265000, 'VIR SEPA SALAIRE ACME'),
    _tx('b2', 3, -89000, 'PRLV SEPA LOYER SCI'),
    _tx('b3', 8, -8640, 'PRLV NAVIGO ANNUEL'),
    _tx('b4', 15, -3499, 'CB AMAZON PAYMENTS'),
    _tx('b5', 16, -1890, 'CB PHARMACIE DU PARC'),
    _tx('b6', 19, -6215, 'CB CARREFOUR CITY'),
    _tx('b7', 21, -1450, 'CB SUMUP *CHEZ PAUL'),
    _tx('b8', 18, -680, 'CB BOULANGERIE MARIE'),
    _tx('b9', 14, -5840, 'CB TOTAL ACCESS'),
    _tx('b10', 10, -2320, 'CB PICARD'),
    _tx('b11', -3, -4500, 'CB DECATHLON'),
  ];

  @override
  Future<List<String>> linkedAccountIds() async => [DemoData.currentAccountId];

  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId ? currentBalance : null;
}
