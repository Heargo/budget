import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_links_setup.dart';
import '../helpers/pump_app.dart';

const _current = DemoData.currentAccountId;
const _joint = DemoData.jointAccountId;

BankTransaction _bank(
  String ref,
  int day,
  int cents,
  String label, {
  String account = _current,
}) => BankTransaction(
  reference: ref,
  accountId: account,
  bookingDate: DateTime(2026, 11, day),
  amount: Money(cents),
  rawLabel: label,
);

Transaction _entry(
  String id,
  int day,
  int cents, {
  TransactionSource source = TransactionSource.manual,
  String? bankReference,
}) => Transaction(
  id: id,
  accountId: _current,
  date: DateTime(2026, 11, day),
  amount: Money(cents),
  categoryId: 'cat-restaurants',
  label: 'Entry $id',
  source: source,
  bankReference: bankReference,
);

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  Future<void> store(
    List<BankTransaction> bank, {
    List<String> done = const [],
  }) async {
    final sync = container.read(bankSyncRepositoryProvider);
    await sync.importNew(bank);
    for (final b in bank) {
      if (done.contains(b.reference)) await sync.settle(b);
    }
  }

  Future<void> addEntries(List<Transaction> entries) async {
    final repo = container.read(transactionRepositoryProvider);
    for (final e in entries) {
      await repo.add(e);
    }
  }

  Future<Transaction> entry(String id) async =>
      (await container.read(transactionRepositoryProvider).getById(id))!;

  Future<List<String>> storedReferences() async => [
    for (final r in await db.select(db.bankTransactions).get()) r.reference,
  ];

  setUp(() async {
    db = await demoDatabase();
    container = bankLinksContainer(db, ForbiddenBankSource());
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('delete', () {
    test(
      'an unlinked transaction leaves the history, no entry changes',
      () async {
        await store([
          _bank('k1', 25, -4500, 'CB A'),
          _bank('k2', 26, -1099, 'CB B'),
        ]);
        final before = await snapshot(db);
        final entriesBefore = before['entries'];

        await container.read(deleteBankTransactionsProvider)(['k1']);

        final refs = await storedReferences();
        expect(refs, isNot(contains('k1')));
        expect(refs, contains('k2'));
        expect((await snapshot(db))['entries'], entriesBefore);
      },
    );

    test('a matched entry stays, loses its reference and becomes manual; a '
        'bank entry keeps its source', () async {
      await addEntries([
        _entry(
          'e-matched',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
        _entry(
          'e-bank',
          26,
          -1099,
          source: TransactionSource.bank,
          bankReference: 'k2',
        ),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB A'), _bank('k2', 26, -1099, 'CB B')],
        done: ['k1', 'k2'],
      );

      await container.read(deleteBankTransactionsProvider)(['k1', 'k2']);

      final matched = await entry('e-matched');
      expect(matched.bankReference, isNull);
      expect(matched.source, TransactionSource.manual);
      expect(matched.amount, const Money(-4500));
      final bank = await entry('e-bank');
      expect(bank.bankReference, isNull);
      expect(bank.source, TransactionSource.bank);
      expect(bank.amount, const Money(-1099));
      expect(await storedReferences(), isNot(contains('k1')));
      expect(await storedReferences(), isNot(contains('k2')));
    });

    test('the history stream emits without the deleted lines', () async {
      await store([
        _bank('k1', 25, -4500, 'CB A'),
        _bank('k2', 26, -1099, 'CB B'),
      ]);
      container.listen(bankHistoryProvider, (_, _) {});
      await container.read(bankHistoryProvider.future);

      await container.read(deleteBankTransactionsProvider)(['k1']);
      await pumpEventQueue();

      final refs = [
        for (final i in container.read(bankHistoryProvider).requireValue)
          i.bank.reference,
      ];
      expect(refs, isNot(contains('k1')));
      expect(refs, contains('k2'));
    });

    test('undo puts back the lines, their status and the links', () async {
      await addEntries([
        _entry(
          'e-matched',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
        _entry(
          'e-bank',
          26,
          -1099,
          source: TransactionSource.bank,
          bankReference: 'k2',
        ),
      ]);
      await store(
        [
          _bank('k1', 25, -4500, 'CB A'),
          _bank('k2', 26, -1099, 'CB B'),
          _bank('k3', 24, -300, 'CB C'),
        ],
        done: ['k1', 'k2'],
      );
      final before = await snapshot(db);

      final undo = await container.read(deleteBankTransactionsProvider)([
        'k1',
        'k2',
        'k3',
      ]);
      expect(await storedReferences(), isNot(contains('k3')));
      await undo();

      expect(await snapshot(db), before);
      expect(await storedStatus(db, 'k1'), 'done');
      expect(await storedStatus(db, 'k3'), isNot('done'));
      final matched = await entry('e-matched');
      expect(matched.bankReference, 'k1');
      expect(matched.source, TransactionSource.matched);
      expect(matched.amount, const Money(-4500));
    });

    test('a deleted transaction the bank sends again is imported by the next '
        'sync', () async {
      final source = FakeBankSource(
        transactions: [_bank('k-again', 26, -999, 'CB TEST REIMPORT')],
      );
      final syncContainer = bankLinksContainer(db, source);
      addTearDown(syncContainer.dispose);
      await syncContainer.read(runSyncProvider)();
      expect(await storedReferences(), contains('k-again'));

      await syncContainer.read(deleteBankTransactionsProvider)(['k-again']);
      expect(await storedReferences(), isNot(contains('k-again')));

      await syncContainer.read(runSyncProvider)();
      expect(await storedReferences(), contains('k-again'));
    });
  });

  group('selectBankPeriod', () {
    final linkedEntry = _entry(
      'e1',
      25,
      -100,
      source: TransactionSource.matched,
      bankReference: 'k25',
    );
    final history = [
      BankHistoryItem(bank: _bank('k22', 22, -100, 'A')),
      BankHistoryItem(bank: _bank('k23', 23, -100, 'B')),
      BankHistoryItem(bank: _bank('k24', 24, -100, 'C', account: _joint)),
      BankHistoryItem(bank: _bank('k25', 25, -100, 'D'), entry: linkedEntry),
      BankHistoryItem(bank: _bank('k27', 27, -100, 'E')),
      BankHistoryItem(bank: _bank('k28', 28, -100, 'F')),
    ];

    List<String> refs(BankPeriodSelection s) => [
      for (final i in s.transactions) i.bank.reference,
    ];

    test('23 to 27 Nov, every account: bounds included', () {
      final s = selectBankPeriod(
        history,
        from: DateTime(2026, 11, 23),
        to: DateTime(2026, 11, 27),
        account: const AccountFilter.all(),
      );

      expect(refs(s), unorderedEquals(['k23', 'k24', 'k25', 'k27']));
      expect(s.linked, 1);
      expect(s.unentered, 3);
    });

    test('one account: only its transactions', () {
      final s = selectBankPeriod(
        history,
        from: DateTime(2026, 11, 23),
        to: DateTime(2026, 11, 27),
        account: const AccountFilter.account(_current),
      );

      expect(refs(s), unorderedEquals(['k23', 'k25', 'k27']));
      expect(s.linked, 1);
      expect(s.unentered, 2);
    });

    test('from after to: nothing', () {
      final s = selectBankPeriod(
        history,
        from: DateTime(2026, 11, 27),
        to: DateTime(2026, 11, 23),
        account: const AccountFilter.all(),
      );

      expect(s.transactions, isEmpty);
      expect(s.linked, 0);
      expect(s.unentered, 0);
    });
  });
}
