import 'package:budget/application/entry.dart';
import 'package:budget/application/operations.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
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

  final november = DateTime(2026, 11);

  Future<OperationsView> view({
    DateTime? month,
    AccountFilter account = const AccountFilter.all(),
    OperationType type = OperationType.all,
    String query = '',
  }) {
    final provider = operationsProvider(
      OperationsFilter(
        month: month ?? november,
        account: account,
        type: type,
        query: query,
      ),
    );
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  List<String> labels(OperationsView v) => [
    for (final day in v.days)
      for (final row in day.rows) row.transaction.label,
  ];

  Future<Transaction> byLabel(String label) async =>
      (await repository.watchAll().first).singleWhere((t) => t.label == label);

  Future<void> addTestTransfer() => addTransfer(
    repository: repository,
    clock: container.read(clockProvider),
    fromAccountId: DemoData.currentAccountId,
    toAccountId: DemoData.jointAccountId,
    amount: const Money(30000),
    label: 'Virement test',
  );

  test('November, all accounts: 21 operations, one group per day, newest '
      'first', () async {
    final v = await view();

    expect(v.days.map((d) => d.day).first, DateTime(2026, 11, 27));
    expect(v.days.map((d) => d.day).last, DateTime(2026, 11, 1));
    expect(v.days, hasLength(16));
    expect(v.days.first.rows.single.transaction.label, 'Boulangerie');
    expect(v.days.first.expenses, const Money(420));
    expect(labels(v), hasLength(21));
  });

  test('a day with two operations groups them and totals only the '
      'expenses', () async {
    await addTransaction(
      repository: repository,
      clock: container.read(clockProvider),
      accountId: DemoData.currentAccountId,
      amount: const Money(1000),
      label: 'Cadeau',
      date: DateTime(2026, 11, 27),
    );

    final v = await view();

    expect(v.days.first.day, DateTime(2026, 11, 27));
    expect(v.days.first.rows, hasLength(2));
    expect(v.days.first.expenses, const Money(420));
    expect(v.days, hasLength(16));
  });

  test('the filtered total is the sum of the visible expenses', () async {
    expect((await view()).total, const Money(204257));
    expect(
      (await view(account: const AccountFilter.account('acc-joint'))).total,
      const Money(31030),
    );
  });

  test('Joint filter: 5 operations', () async {
    final v = await view(
      account: const AccountFilter.account(DemoData.jointAccountId),
    );

    expect(
      labels(v),
      unorderedEquals([
        'Pharmacie du Marché',
        'Cinéma',
        'Courses drive',
        'Restaurant',
        'Courses du mois',
      ]),
    );
  });

  test(
    'type Revenus: Salaire and the health refund; Dépenses excludes them',
    () async {
      expect(labels(await view(type: OperationType.income)), [
        'Remboursement santé',
        'Salaire',
      ]);
      final expenses = await view(type: OperationType.expense);
      expect(labels(expenses), hasLength(18));
      expect(labels(expenses), isNot(contains('Salaire')));
    },
  );

  test('search "pharma" finds the two Pharmacie operations', () async {
    expect(labels(await view(query: 'pharma')), [
      'Pharmacie du Marché',
      'Pharmacie',
    ]);
  });

  test('search ignores case and accents: "CINEMA" finds Cinéma et '
      'concert', () async {
    expect(labels(await view(query: 'CINEMA')), [
      'Cinéma',
      'Cinéma et concert',
    ]);
  });

  test('search matches the category name: "courses" finds the Courses '
      'category and the label', () async {
    final v = await view(query: 'courses');

    expect(
      labels(v),
      unorderedEquals([
        'Auchan',
        'Carrefour City',
        'Boulangerie',
        'Monoprix',
        'Courses drive',
        'Courses du mois',
      ]),
    );
    expect(v.total, const Money(52690));
  });

  test(
    'search "sante" finds Santé operations through their category',
    () async {
      expect(labels(await view(query: 'sante')), [
        'Pharmacie du Marché',
        'Remboursement santé',
        'Pharmacie',
      ]);
    },
  );

  test('another month holds only its own operation: Salle de sport in '
      'October', () async {
    final v = await view(month: DateTime(2026, 10));

    expect(labels(v), ['Salle de sport']);
    expect(v.total, const Money(2990));
  });

  test('a transfer Courant → Joint is one row, keyed by its debit movement, '
      'and is not counted as an expense', () async {
    await addTestTransfer();
    final movements = (await repository.watchAll().first)
        .where((t) => t.transferId != null && t.transferId != 'tr-01')
        .toList();
    final debit = movements.singleWhere((t) => t.amount.cents < 0);

    final v = await view();

    final rows = [for (final d in v.days) ...d.rows];
    expect(rows, hasLength(22));
    final row = rows.singleWhere((r) => r.transaction.label == 'Virement test');
    expect(row.id, debit.id);
    expect(row.transaction.accountId, DemoData.currentAccountId);
    expect(row.toAccountId, DemoData.jointAccountId);
    expect(v.total, const Money(204257));
    // The demo's own transfer to the Livret A and this one.
    expect(labels(await view(type: OperationType.transfer)), hasLength(2));
    expect(
      (await view(type: OperationType.expense)).days.expand((d) => d.rows),
      hasLength(18),
    );
  });

  test('deleteTransaction on the debit movement of a transfer removes both '
      'movements', () async {
    await addTestTransfer();
    final debit = (await repository.watchAll().first).singleWhere(
      (t) =>
          t.transferId != null && t.transferId != 'tr-01' && t.amount.cents < 0,
    );

    await deleteTransaction(repository: repository, id: debit.id);

    expect(
      (await repository.watchAll().first).where(
        (t) => t.transferId != null && t.transferId != 'tr-01',
      ),
      isEmpty,
    );
  });

  group('bank-validated operations', () {
    Transaction withAmount(Transaction t, Money amount) => Transaction(
      id: t.id,
      accountId: t.accountId,
      date: t.date,
      amount: amount,
      categoryId: t.categoryId,
      label: t.label,
      source: t.source,
    );

    test('updateTransaction still refuses a new amount on a matched entry '
        'without the override', () async {
      final matched = await byLabel('Carrefour City');

      await expectLater(
        updateTransaction(
          repository: repository,
          transaction: withAmount(matched, const Money(-3000)),
        ),
        throwsA(isA<FixedByBank>()),
      );
      expect((await byLabel('Carrefour City')).amount, const Money(-2340));
    });

    test('overrideBank: true accepts the new amount and keeps the source '
        '(matched)', () async {
      final matched = await byLabel('Carrefour City');

      await updateTransaction(
        repository: repository,
        transaction: withAmount(matched, const Money(-3000)),
        overrideBank: true,
      );

      final after = await byLabel('Carrefour City');
      expect(after.amount, const Money(-3000));
      expect(after.source, TransactionSource.matched);
    });

    test(
      'overrideBank: true also accepts a new date on a bank entry',
      () async {
        final bank = await byLabel('Auchan');

        await updateTransaction(
          repository: repository,
          transaction: Transaction(
            id: bank.id,
            accountId: bank.accountId,
            date: DateTime(2026, 11, 6),
            amount: bank.amount,
            categoryId: bank.categoryId,
            label: bank.label,
            source: bank.source,
          ),
          overrideBank: true,
        );

        final after = await byLabel('Auchan');
        expect(after.date, DateTime(2026, 11, 6));
        expect(after.source, TransactionSource.bank);
      },
    );
  });
}
