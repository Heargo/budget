import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';

// Synthetic history for the Savings tab, clock on 2026-11-27. Amounts in
// euros, all literal. "in" = income, "out" = expense on the current account;
// transfers are pairs of opposite movements sharing a transferId.
//
//   month     income   expenses  to savings   brut (in - out)
//   2024-09   2 800    2 500     -            +300
//   2025-06   3 000    2 000     -            +1 000
//   2025-12   3 050    3 390     +300         -198 (the 142 interest counts
//                                              as income: 3 192 - 3 390)
//   2026-03   2 650    2 130     +300         +520 (+100 transfer to Joint)
//   2026-07   2 650    2 405     -600         +245 (withdrawal)
//   2026-11   2 700    2 400     +300         +300 (current month)
//
// Savings account: 2025-12 interest +142 on the 31st.
// Savings variation (deposits - withdrawals + interest): 2025-12 +442,
// 2026-03 +300, 2026-07 -600, 2026-11 +300.

const currentId = 'acc-current';
const jointId = 'acc-joint';
const savingsId = 'acc-savings';

const _zero = Money(0);

const currentAccount = Account(
  id: currentId,
  name: 'Compte courant',
  shortName: 'Courant',
  number: '4821',
  kind: AccountKind.current,
  colorRef: ColorRef.palette(0),
  openingBalance: _zero,
);
const jointAccount = Account(
  id: jointId,
  name: 'Compte joint',
  shortName: 'Joint',
  number: '1307',
  kind: AccountKind.joint,
  colorRef: ColorRef.palette(1),
  openingBalance: _zero,
);
const savingsAccount = Account(
  id: savingsId,
  name: 'Livret A',
  shortName: 'Livret',
  number: '0954',
  kind: AccountKind.savings,
  colorRef: ColorRef.palette(2),
  openingBalance: _zero,
);

Transaction _tx(
  String id,
  String account,
  DateTime date,
  int cents, {
  String? transferId,
}) => Transaction(
  id: id,
  accountId: account,
  date: date,
  amount: Money(cents),
  label: id,
  source: TransactionSource.manual,
  transferId: transferId,
);

/// A transfer: [cents] leaves [from] and enters [to].
List<Transaction> _transfer(
  String id,
  String from,
  String to,
  DateTime date,
  int cents,
) => [
  _tx('$id-out', from, date, -cents, transferId: id),
  _tx('$id-in', to, date, cents, transferId: id),
];

/// The history described above.
List<Transaction> savingsHistory() => [
  _tx('in-2024-09', currentId, DateTime(2024, 9, 5), 280000),
  _tx('out-2024-09', currentId, DateTime(2024, 9, 20), -250000),
  _tx('in-2025-06', currentId, DateTime(2025, 6, 10), 300000),
  _tx('out-2025-06', currentId, DateTime(2025, 6, 15), -200000),
  _tx('in-2025-12', currentId, DateTime(2025, 12, 5), 305000),
  _tx('out-2025-12', currentId, DateTime(2025, 12, 20), -339000),
  ..._transfer(
    't-2025-12',
    currentId,
    savingsId,
    DateTime(2025, 12, 10),
    30000,
  ),
  _tx('interest-2025-12', savingsId, DateTime(2025, 12, 31), 14200),
  _tx('in-2026-03', currentId, DateTime(2026, 3, 3), 265000),
  _tx('out-2026-03', currentId, DateTime(2026, 3, 20), -213000),
  ..._transfer('t-2026-03', currentId, savingsId, DateTime(2026, 3, 10), 30000),
  ..._transfer('j-2026-03', currentId, jointId, DateTime(2026, 3, 12), 10000),
  _tx('in-2026-07', currentId, DateTime(2026, 7, 2), 265000),
  _tx('out-2026-07', currentId, DateTime(2026, 7, 18), -240500),
  ..._transfer('t-2026-07', savingsId, currentId, DateTime(2026, 7, 12), 60000),
  _tx('in-2026-11', currentId, DateTime(2026, 11, 3), 270000),
  _tx('out-2026-11', currentId, DateTime(2026, 11, 15), -240000),
  ..._transfer(
    't-2026-11',
    currentId,
    savingsId,
    DateTime(2026, 11, 10),
    30000,
  ),
];

/// Loads the accounts and [savingsHistory] into [db]. Without the savings
/// account ([withSavings] false) the transfers to it are left out.
Future<void> seedSavingsHistory(
  AppDatabase db, {
  bool withSavings = true,
}) async {
  final accounts = DriftAccountRepository(db);
  await accounts.add(currentAccount);
  await accounts.add(jointAccount);
  if (withSavings) await accounts.add(savingsAccount);
  final transactions = DriftTransactionRepository(db);
  for (final t in savingsHistory()) {
    if (!withSavings && t.accountId == savingsId) continue;
    await transactions.add(t);
  }
}
