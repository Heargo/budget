import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/transaction_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late TransactionRepository repository;

  setUp(() async {
    db = await demoDatabase();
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

  Future<List<Transaction>> all() => repository.watchAll().first;

  Future<Transaction> byLabel(String label) async =>
      (await all()).singleWhere((t) => t.label == label);

  test(
    'addTransaction writes the date it is given, not the clock day',
    () async {
      await addTransaction(
        repository: repository,
        clock: container.read(clockProvider),
        date: DateTime(2026, 11, 26),
        accountId: DemoData.currentAccountId,
        amount: const Money(-1000),
        label: 'Hier',
        categoryId: 'cat-groceries',
      );

      expect((await byLabel('Hier')).date, DateTime(2026, 11, 26));
    },
  );

  test('addTransfer writes the given date on both movements', () async {
    await addTransfer(
      repository: repository,
      clock: container.read(clockProvider),
      date: DateTime(2026, 10, 31),
      fromAccountId: DemoData.currentAccountId,
      toAccountId: DemoData.jointAccountId,
      amount: const Money(30000),
      label: 'Virement daté',
    );

    final movements = (await all()).where((t) => t.label == 'Virement daté');
    expect(movements, hasLength(2));
    expect(movements.map((t) => t.date), [
      DateTime(2026, 10, 31),
      DateTime(2026, 10, 31),
    ]);
  });

  test('updateTransaction changes the date of a manual entry', () async {
    final bakery = await byLabel('Boulangerie');

    await updateTransaction(
      repository: repository,
      transaction: Transaction(
        id: bakery.id,
        accountId: bakery.accountId,
        date: DateTime(2026, 11, 20),
        amount: bakery.amount,
        categoryId: bakery.categoryId,
        label: bakery.label,
        source: bakery.source,
      ),
    );

    expect((await byLabel('Boulangerie')).date, DateTime(2026, 11, 20));
  });

  test('updateTransaction refuses a new date on a matched entry', () async {
    final carrefour = await byLabel('Carrefour City');

    await expectLater(
      updateTransaction(
        repository: repository,
        transaction: Transaction(
          id: carrefour.id,
          accountId: carrefour.accountId,
          date: DateTime(2026, 11, 20),
          amount: carrefour.amount,
          categoryId: carrefour.categoryId,
          label: carrefour.label,
          source: carrefour.source,
        ),
      ),
      throwsA(isA<BudgetError>()),
    );

    expect((await byLabel('Carrefour City')).date, DateTime(2026, 11, 26));
  });
}
