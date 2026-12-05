import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

const gapAccount = DemoData.currentAccountId;

/// App balance of the mockup (`?screen=gap`): 2 148,62 €.
const mockAppBalance = Money(214862);

/// Bank balance of the mockup: 2 064,02 €, a gap of +84,60 €.
const mockBankBalance = Money(206402);

/// A [FakeBankSource] that also serves a balance and can lose its access.
class BalancedBankSource extends FakeBankSource {
  BalancedBankSource({
    super.transactions,
    this.balances = const {},
    this.expired = false,
    this.linked = const [],
  });

  final Map<String, Money> balances;
  bool expired;

  /// The app accounts reported as linked to the bank.
  final List<String> linked;

  @override
  Future<List<String>> linkedAccountIds() async => linked;

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async {
    if (expired) throw const BankAuthExpired();
    return super.fetchTransactions(accountId, from, to);
  }

  @override
  Future<Money?> fetchBalance(String accountId) async {
    if (expired) throw const BankAuthExpired();
    return balances[accountId];
  }
}

// Day offsets are relative to 27/11/2026.
DateTime _d(int offset) => DateTime(2026, 11, 27 + offset);

Transaction gapEntry(
  String id,
  DateTime date,
  int cents,
  String label, {
  String? bankReference,
}) => Transaction(
  id: id,
  accountId: gapAccount,
  date: date,
  amount: Money(cents),
  label: label,
  source: bankReference == null
      ? TransactionSource.manual
      : TransactionSource.matched,
  bankReference: bankReference,
);

BankTransaction gapBank(String ref, DateTime date, int cents, String label) =>
    BankTransaction(
      reference: ref,
      accountId: gapAccount,
      bookingDate: date,
      amount: Money(cents),
      rawLabel: label,
    );

final mockupEntries = [
  gapEntry('a1', _d(-26), 265000, 'Salaire', bankReference: 'b1'),
  gapEntry('a2', _d(-24), -89000, 'Loyer', bankReference: 'b2'),
  gapEntry('a3', _d(-19), -8640, 'Navigo', bankReference: 'b3'),
  gapEntry('a4', _d(-16), -3499, 'Amazon'),
  gapEntry('a5', _d(-15), -950, 'Kebab'),
  gapEntry('a6', _d(-14), -1890, 'Pharmacie'),
  gapEntry('a7', _d(-10), -6215, 'Carrefour'),
  gapEntry('a8', _d(-7), -1450, 'Resto midi'),
  gapEntry('a9', _d(-2), -2730, 'Courses Lidl'),
  gapEntry('a10', _d(-1), -1200, 'Cinéma'),
  gapEntry('a11', _d(-57), 265000, 'Salaire', bankReference: 'b12'),
  gapEntry('a12', _d(-55), -89000, 'Loyer', bankReference: 'b13'),
];

final mockupBank = [
  gapBank('b1', _d(-26), 265000, 'VIR SEPA SALAIRE ACME'),
  gapBank('b2', _d(-24), -89000, 'PRLV SEPA LOYER SCI'),
  gapBank('b3', _d(-19), -8640, 'PRLV NAVIGO ANNUEL'),
  gapBank('b4', _d(-12), -3499, 'CB AMAZON PAYMENTS'),
  gapBank('b5', _d(-11), -1890, 'CB PHARMACIE DU PARC'),
  gapBank('b6', _d(-8), -6215, 'CB CARREFOUR CITY'),
  gapBank('b7', _d(-6), -1450, 'CB SUMUP *CHEZ PAUL'),
  gapBank('b8', _d(-9), -680, 'CB BOULANGERIE MARIE'),
  gapBank('b9', _d(-13), -5840, 'CB TOTAL ACCESS'),
  gapBank('b10', _d(-17), -2320, 'CB PICARD'),
  gapBank('b11', _d(-30), -4500, 'CB DECATHLON'),
  gapBank('b12', _d(-57), 265000, 'VIR SEPA SALAIRE ACME'),
  gapBank('b13', _d(-55), -89000, 'PRLV SEPA LOYER SCI'),
];

class GapHarness {
  GapHarness(this.db, this.container, this.source);

  final AppDatabase db;
  final ProviderContainer container;
  final BalancedBankSource source;
}

/// The demo database where the current account holds only the mockup entries
/// (plus one on 1 September that brings the balance to 2 148,62 €), a bank
/// serving the mockup history and balance, and the clock on 27/11/2026.
Future<GapHarness> gapHarness({
  List<Transaction> extraEntries = const [],
  List<BankTransaction> extraBank = const [],
  bool expired = false,
  List<String> linked = const [],
}) async {
  final db = await demoDatabase();
  final source = BalancedBankSource(
    transactions: [...mockupBank, ...extraBank],
    balances: {gapAccount: mockBankBalance},
    expired: expired,
    linked: linked,
  );
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(DateTime(2026, 11, 27))),
      bankSourceProvider.overrideWithValue(source),
    ],
  );
  addTearDown(() async {
    container.dispose();
    await db.close();
  });
  final repo = container.read(transactionRepositoryProvider);
  for (var i = 1; i <= 10; i++) {
    await repo.delete('tx-${i.toString().padLeft(2, '0')}');
  }
  // What the mockup history adds to the current account, and the stored
  // bank history: the review starts from the mockup entries only.
  for (final id in ['tx-04b', 'tx-15', 'tx-16', 'tx-17', 'tx-18', 'tx-19']) {
    await repo.delete(id);
  }
  await repo.delete('tx-21');
  await repo.delete('tx-21b');
  await db.delete(db.bankTransactions).go();
  await db.customStatement(
    'UPDATE accounts SET opening_balance = 148089 WHERE id = ?',
    [gapAccount],
  );
  for (final e in [
    ...mockupEntries,
    gapEntry('e-before', DateTime(2026, 9, 1), -258653, 'Ancien'),
    ...extraEntries,
  ]) {
    await repo.add(e);
  }
  return GapHarness(db, container, source);
}

/// Status of the stored bank transaction [reference], null when not stored.
Future<String?> bankStatus(AppDatabase db, String reference) async {
  final rows = await db.select(db.bankTransactions).get();
  for (final r in rows) {
    if (r.reference == reference) return r.status;
  }
  return null;
}

Future<Money> balanceOf(ProviderContainer c, String accountId) =>
    c.read(accountRepositoryProvider).watchBalance(accountId).first;

BankTransaction mockupBankTx(String ref) =>
    mockupBank.firstWhere((b) => b.reference == ref);

Transaction mockupEntry(String id) =>
    mockupEntries.firstWhere((e) => e.id == id);
