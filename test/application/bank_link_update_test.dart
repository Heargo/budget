import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/transaction_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_link_setup.dart';
import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late TransactionRepository repository;

  setUp(() async {
    db = await demoDatabase();
    await linkDemoToBank(db);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    repository = container.read(transactionRepositoryProvider);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Transaction> byId(String id) async => (await repository.getById(id))!;

  Transaction changed(Transaction t, {DateTime? date, Money? amount}) =>
      Transaction(
        id: t.id,
        accountId: t.accountId,
        date: date ?? t.date,
        amount: amount ?? t.amount,
        categoryId: t.categoryId,
        label: t.label,
        source: t.source,
        bankReference: t.bankReference,
      );

  test('changing the date of the matched Carrefour City is saved without '
      'FixedByBank', () async {
    final entry = await byId('tx-09');

    await updateTransaction(
      repository: repository,
      transaction: changed(entry, date: DateTime(2026, 11, 20)),
    );

    final after = await byId('tx-09');
    expect(after.date, DateTime(2026, 11, 20));
    expect(after.amount, const Money(-2340));
    expect(after.bankReference, carrefourRef);
  });

  test('changing the date of the bank Navigo is saved without '
      'FixedByBank', () async {
    final entry = await byId('tx-04');

    await updateTransaction(
      repository: repository,
      transaction: changed(entry, date: DateTime(2026, 11, 9)),
    );

    expect((await byId('tx-04')).date, DateTime(2026, 11, 9));
  });

  test('changing the amount of the matched Carrefour City still throws '
      'FixedByBank and keeps the entry', () async {
    final entry = await byId('tx-09');

    await expectLater(
      updateTransaction(
        repository: repository,
        transaction: changed(entry, amount: const Money(-2500)),
      ),
      throwsA(isA<FixedByBank>()),
    );

    expect((await byId('tx-09')).amount, const Money(-2340));
  });

  test('changing amount and date together still throws FixedByBank', () async {
    final entry = await byId('tx-04');

    await expectLater(
      updateTransaction(
        repository: repository,
        transaction: changed(
          entry,
          amount: const Money(-15000),
          date: DateTime(2026, 11, 9),
        ),
      ),
      throwsA(isA<FixedByBank>()),
    );

    expect((await byId('tx-04')).date, DateTime(2026, 11, 8));
  });

  test('overrideBank still lets the amount change', () async {
    final entry = await byId('tx-09');

    await updateTransaction(
      repository: repository,
      transaction: changed(entry, amount: const Money(-2500)),
      overrideBank: true,
    );

    expect((await byId('tx-09')).amount, const Money(-2500));
  });
}
