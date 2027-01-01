import 'package:budget/application/entry.dart';
import 'package:budget/application/people_stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/joint_fixtures.dart';
import '../helpers/pump_app.dart';

/// Seam: [setDoneBy] on the in-memory database, when the operation changed or
/// went away since the People tab showed it.
void main() {
  late AppDatabase db;
  late DriftTransactionRepository transactions;

  setUp(() async {
    db = await demoDatabase();
    await setJointPeople(db);
    transactions = DriftTransactionRepository(db);
  });

  tearDown(() => db.close());

  Future<void> set(String id, String? personId) => setDoneBy(
    repository: transactions,
    accounts: DriftAccountRepository(db),
    transactionId: id,
    personId: personId,
  );

  test('undoing keeps what changed on the operation in between', () async {
    await set('tx-13', lea.id);
    final t = (await transactions.getById('tx-13'))!;
    expect(t.personId, lea.id);
    await transactions.update(
      Transaction(
        id: t.id,
        accountId: t.accountId,
        date: DateTime(2026, 11, 20),
        amount: const Money(-2500),
        categoryId: t.categoryId,
        label: 'Cinéma et pop-corn',
        source: TransactionSource.matched,
        bankReference: 'bank-ref',
        personId: t.personId,
      ),
    );

    await set('tx-13', null);

    final after = (await transactions.getById('tx-13'))!;
    expect(after.personId, isNull);
    expect(after.label, 'Cinéma et pop-corn');
    expect(after.amount, const Money(-2500));
    expect(after.date, DateTime(2026, 11, 20));
    expect(after.source, TransactionSource.matched);
    expect(after.bankReference, 'bank-ref');
  });

  test('an operation deleted in between is left alone', () async {
    await deleteTransaction(repository: transactions, id: 'tx-13');

    await set('tx-13', lea.id);

    expect(await transactions.getById('tx-13'), isNull);
  });
}
