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

  Future<List<Transaction>> addTestTransfer() async {
    await addTransfer(
      repository: repository,
      clock: container.read(clockProvider),
      fromAccountId: DemoData.currentAccountId,
      toAccountId: DemoData.jointAccountId,
      amount: const Money(30000),
      label: 'Virement test',
    );
    return (await all())
        .where((t) => t.transferId != null && t.transferId != 'tr-01')
        .toList();
  }

  test('updateTransaction on the manual Boulangerie: 4,20 becomes 5,00 and '
      'the other fields stay', () async {
    final bakery = await byLabel('Boulangerie');
    final before = (await all()).length;

    await updateTransaction(
      repository: repository,
      transaction: Transaction(
        id: bakery.id,
        accountId: bakery.accountId,
        date: bakery.date,
        amount: const Money(-500),
        categoryId: bakery.categoryId,
        label: bakery.label,
        source: bakery.source,
      ),
    );

    final after = await byLabel('Boulangerie');
    expect(after.id, bakery.id);
    expect(after.amount, const Money(-500));
    expect(after.date, DateTime(2026, 11, 27));
    expect(after.categoryId, 'cat-groceries');
    expect(after.accountId, DemoData.currentAccountId);
    expect(await all(), hasLength(before));
  });

  test(
    'updateTransaction: category and label of a manual entry change',
    () async {
      final bakery = await byLabel('Boulangerie');

      await updateTransaction(
        repository: repository,
        transaction: Transaction(
          id: bakery.id,
          accountId: bakery.accountId,
          date: bakery.date,
          amount: bakery.amount,
          categoryId: 'cat-restaurants',
          label: 'Pain au chocolat',
          source: bakery.source,
        ),
      );

      final after = (await all()).singleWhere((t) => t.id == bakery.id);
      expect(after.categoryId, 'cat-restaurants');
      expect(after.label, 'Pain au chocolat');
      expect(after.amount, const Money(-420));
    },
  );

  test('updateTransaction refuses a new amount on a matched entry and '
      'leaves it untouched', () async {
    final carrefour = await byLabel('Carrefour City');

    await expectLater(
      updateTransaction(
        repository: repository,
        transaction: Transaction(
          id: carrefour.id,
          accountId: carrefour.accountId,
          date: carrefour.date,
          amount: const Money(-9999),
          categoryId: carrefour.categoryId,
          label: carrefour.label,
          source: carrefour.source,
        ),
      ),
      throwsA(isA<BudgetError>()),
    );

    expect((await byLabel('Carrefour City')).amount, const Money(-2340));
  });

  test('updateTransaction accepts a new date on a bank entry', () async {
    final rent = await byLabel('Loyer');

    await updateTransaction(
      repository: repository,
      transaction: Transaction(
        id: rent.id,
        accountId: rent.accountId,
        date: DateTime(2026, 11, 10),
        amount: rent.amount,
        categoryId: rent.categoryId,
        label: rent.label,
        source: rent.source,
      ),
    );

    expect((await byLabel('Loyer')).date, DateTime(2026, 11, 10));
  });

  test('updateTransaction on a matched entry still changes category and '
      'label', () async {
    final carrefour = await byLabel('Carrefour City');

    await updateTransaction(
      repository: repository,
      transaction: Transaction(
        id: carrefour.id,
        accountId: carrefour.accountId,
        date: carrefour.date,
        amount: carrefour.amount,
        categoryId: 'cat-restaurants',
        label: 'Carrefour Market',
        source: carrefour.source,
      ),
    );

    final after = (await all()).singleWhere((t) => t.id == carrefour.id);
    expect(after.categoryId, 'cat-restaurants');
    expect(after.label, 'Carrefour Market');
    expect(after.amount, const Money(-2340));
  });

  test('updateTransaction on one movement of a transfer changes both: '
      '300 becomes 450, label follows', () async {
    final movements = await addTestTransfer();
    expect(movements, hasLength(2));
    final out = movements.singleWhere((t) => t.amount.cents < 0);

    await updateTransaction(
      repository: repository,
      transaction: Transaction(
        id: out.id,
        accountId: out.accountId,
        date: out.date,
        amount: const Money(-45000),
        label: 'Virement modifié',
        source: out.source,
        transferId: out.transferId,
      ),
    );

    final after = (await all()).where((t) => t.transferId == out.transferId);
    expect(after, hasLength(2));
    expect(after.map((t) => t.amount.cents).toList()..sort(), [-45000, 45000]);
    expect(after.every((t) => t.label == 'Virement modifié'), isTrue);
    expect(
      after.singleWhere((t) => t.amount.cents > 0).accountId,
      DemoData.jointAccountId,
    );
  });

  test('deleteTransaction removes a manual entry and only it', () async {
    final bakery = await byLabel('Boulangerie');
    final before = (await all()).length;

    await deleteTransaction(repository: repository, id: bakery.id);

    final after = await all();
    expect(after, hasLength(before - 1));
    expect(after.any((t) => t.id == bakery.id), isFalse);
  });

  test(
    'deleteTransaction on one movement of a transfer removes both',
    () async {
      final movements = await addTestTransfer();
      final before = (await all()).length;

      await deleteTransaction(repository: repository, id: movements.first.id);

      final after = await all();
      expect(after, hasLength(before - 2));
      expect(
        after.any((t) => t.transferId != null && t.transferId != 'tr-01'),
        isFalse,
      );
    },
  );
}
