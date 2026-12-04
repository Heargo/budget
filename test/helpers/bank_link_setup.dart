import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:drift/drift.dart';

/// The bank transaction behind Carrefour City (`tx-09`, 26 Nov, −23,40 €):
/// booked two days after the entry.
const carrefourRef = 'REF-CC-0001';
const carrefourRawLabel = 'CB CARREFOUR CITY';

/// The bank transaction behind Navigo (`tx-04`, 8 Nov), booked two days later.
const navigoRef = 'REF-NAV-0001';
const navigoRawLabel = 'PRLV NAVIGO MENSUEL';

/// Links Carrefour City and Navigo to their bank transaction in [db]. With
/// [withBankRows] false only the `bankReference` is set: the bank history
/// was purged.
Future<void> linkDemoToBank(AppDatabase db, {bool withBankRows = true}) async {
  for (final (id, ref) in [('tx-09', carrefourRef), ('tx-04', navigoRef)]) {
    await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(bankReference: Value(ref)),
    );
  }
  if (!withBankRows) return;
  await db
      .into(db.bankTransactions)
      .insert(
        BankTransactionsCompanion.insert(
          id: 'bt-cc',
          accountId: DemoData.currentAccountId,
          reference: carrefourRef,
          bookingDate: DateTime(2026, 11, 28),
          amount: -2340,
          rawLabel: carrefourRawLabel,
        ),
      );
  await db
      .into(db.bankTransactions)
      .insert(
        BankTransactionsCompanion.insert(
          id: 'bt-nav',
          accountId: DemoData.currentAccountId,
          reference: navigoRef,
          bookingDate: DateTime(2026, 11, 10),
          amount: -14860,
          rawLabel: navigoRawLabel,
        ),
      );
}
