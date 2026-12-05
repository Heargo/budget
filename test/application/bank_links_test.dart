import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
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
  String? categoryId = 'cat-restaurants',
}) => Transaction(
  id: id,
  accountId: _current,
  date: DateTime(2026, 11, day),
  amount: Money(cents),
  categoryId: categoryId,
  label: 'Entry $id',
  source: source,
  bankReference: bankReference,
);

void main() {
  late AppDatabase db;
  late ForbiddenBankSource forbidden;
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

  Future<Money> balance() =>
      container.read(accountRepositoryProvider).watchBalance(_current).first;

  setUp(() async {
    db = await demoDatabase();
    forbidden = ForbiddenBankSource();
    container = bankLinksContainer(db, forbidden);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('history', () {
    test('lists every stored bank transaction with the entry carrying its '
        'reference, without calling the bank', () async {
      await addEntries([
        _entry(
          'e-linked',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
      ]);
      await store(
        [
          _bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS'),
          _bank('k2', 26, -1099, 'PAYPAL *SPOTIFY 35314'),
          _bank('k3', 24, -2100, 'CB PATHE', account: _joint),
        ],
        done: ['k1'],
      );
      container.listen(bankHistoryProvider, (_, _) {});

      final history = await container.read(bankHistoryProvider.future);

      expect(
        history.map((i) => i.bank.reference).toSet(),
        containsAll(['k1', 'k2', 'k3']),
      );
      final byRef = {for (final i in history) i.bank.reference: i};
      expect(byRef['k1']!.entry?.id, 'e-linked');
      expect(byRef['k1']!.bank.amount, const Money(-4500));
      expect(byRef['k2']!.entry, isNull);
      expect(byRef['k3']!.bank.accountId, _joint);
      expect(forbidden.calls, 0);
    });

    test('a sync that imports a transaction makes the stream emit the new '
        'line', () async {
      final source = FakeBankSource(
        transactions: [_bank('k-new', 20, -999, 'CB TEST NOUVEAU')],
      );
      final syncContainer = bankLinksContainer(db, source);
      addTearDown(syncContainer.dispose);
      final seen = <List<String>>[];
      syncContainer.listen(bankHistoryProvider, (_, next) {
        final v = next.value;
        if (v != null) seen.add([for (final i in v) i.bank.reference]);
      }, fireImmediately: true);
      await syncContainer.read(bankHistoryProvider.future);
      final before = seen.last;
      expect(before, isNot(contains('k-new')));

      await syncContainer.read(runSyncProvider)();
      await pumpEventQueue();

      expect(seen.last, unorderedEquals([...before, 'k-new']));
    });
  });

  group('link', () {
    test('turns a manual entry into matched, keeps its date, settles the '
        'bank transaction', () async {
      await addEntries([_entry('e1', 26, -4500)]);
      await store([_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')]);

      await container.read(linkBankTransactionProvider)('k1', 'e1');

      final e = await entry('e1');
      expect(e.source, TransactionSource.matched);
      expect(e.bankReference, 'k1');
      expect(e.date, DateTime(2026, 11, 26));
      expect(e.amount, const Money(-4500));
      expect(await storedStatus(db, 'k1'), 'done');
    });

    test('an entry of source bank stays bank', () async {
      await addEntries([
        _entry('e1', 25, -4500, source: TransactionSource.bank),
      ]);
      await store([_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')]);

      await container.read(linkBankTransactionProvider)('k1', 'e1');

      final e = await entry('e1');
      expect(e.source, TransactionSource.bank);
      expect(e.bankReference, 'k1');
    });

    test('linking a transaction already linked elsewhere frees the old '
        'entry: never two entries with the same reference', () async {
      await addEntries([
        _entry(
          'e-old',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
        _entry('e-new', 26, -4500),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')],
        done: ['k1'],
      );

      await container.read(linkBankTransactionProvider)('k1', 'e-new');

      final old = await entry('e-old');
      expect(old.bankReference, isNull);
      expect(old.source, TransactionSource.manual);
      expect((await entry('e-new')).bankReference, 'k1');
      final all = await container
          .read(transactionRepositoryProvider)
          .watchAll()
          .first;
      expect(all.where((t) => t.bankReference == 'k1').map((t) => t.id), [
        'e-new',
      ]);
      expect(await storedStatus(db, 'k1'), 'done');
    });

    test('linking an entry already linked to another bank transaction puts '
        'the old one back to pending', () async {
      await addEntries([
        _entry(
          'e1',
          25,
          -1000,
          source: TransactionSource.matched,
          bankReference: 'k2',
        ),
      ]);
      await store(
        [_bank('k2', 25, -1000, 'CB UN'), _bank('k3', 25, -1000, 'CB DEUX')],
        done: ['k2'],
      );

      await container.read(linkBankTransactionProvider)('k3', 'e1');

      expect((await entry('e1')).bankReference, 'k3');
      expect(await storedStatus(db, 'k2'), 'pending');
      expect(await storedStatus(db, 'k3'), 'done');
    });

    test('different amounts without correctAmount: typed error and nothing '
        'written', () async {
      await addEntries([_entry('e1', 25, -4500)]);
      await store([_bank('k1', 25, -5400, 'CB SUMUP *LE PETIT BIS')]);
      final before = await snapshot(db);

      await expectLater(
        container.read(linkBankTransactionProvider)('k1', 'e1'),
        throwsA(isA<AmountMismatch>()),
      );

      expect(await snapshot(db), before);
    });

    test('different amounts with correctAmount: the entry takes the bank '
        'amount and the balance drops by 9,00 €', () async {
      await addEntries([_entry('e1', 25, -4500)]);
      await store([_bank('k1', 25, -5400, 'CB SUMUP *LE PETIT BIS')]);
      final before = await balance();

      await container.read(linkBankTransactionProvider)(
        'k1',
        'e1',
        correctAmount: true,
      );

      expect((await entry('e1')).amount, const Money(-5400));
      expect((await balance()).cents, before.cents - 900);
      expect(await storedStatus(db, 'k1'), 'done');
    });

    test('undo restores the exact state of before, links of both sides and '
        'corrected amount included', () async {
      await addEntries([
        _entry(
          'e-old',
          25,
          -5400,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
        _entry('e-new', 26, -4500, bankReference: null),
        _entry(
          'e-other',
          24,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k2',
        ),
      ]);
      await store(
        [
          _bank('k1', 25, -5400, 'CB SUMUP *LE PETIT BIS'),
          _bank('k2', 24, -4500, 'CB AUTRE'),
        ],
        done: ['k1', 'k2'],
      );
      final before = await snapshot(db);

      final undo = await container.read(linkBankTransactionProvider)(
        'k1',
        'e-new',
        correctAmount: true,
      );
      expect(await snapshot(db), isNot(before));
      await undo();

      expect(await snapshot(db), before);
    });
  });

  group('unlink', () {
    test('a matched entry goes back to manual and the bank transaction to '
        'pending', () async {
      await addEntries([
        _entry(
          'e1',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')],
        done: ['k1'],
      );

      await container.read(unlinkBankTransactionProvider)('k1');

      final e = await entry('e1');
      expect(e.bankReference, isNull);
      expect(e.source, TransactionSource.manual);
      expect(await storedStatus(db, 'k1'), 'pending');
    });

    test('an entry of source bank keeps its source', () async {
      await addEntries([
        _entry(
          'e1',
          25,
          -4500,
          source: TransactionSource.bank,
          bankReference: 'k1',
        ),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')],
        done: ['k1'],
      );

      await container.read(unlinkBankTransactionProvider)('k1');

      final e = await entry('e1');
      expect(e.bankReference, isNull);
      expect(e.source, TransactionSource.bank);
    });

    test('undo restores the exact state of before', () async {
      await addEntries([
        _entry(
          'e1',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')],
        done: ['k1'],
      );
      final before = await snapshot(db);

      final undo = await container.read(unlinkBankTransactionProvider)('k1');
      await undo();

      expect(await snapshot(db), before);
    });
  });

  group('add from the bank', () {
    test('CB SNCF CONNECT PARIS: a linked entry of source bank, filed by the '
        'rule CB SNCF* under Transport', () async {
      await container
          .read(bankSyncRepositoryProvider)
          .addRule(
            const LearnedRule(pattern: 'CB SNCF*', categoryId: 'cat-transport'),
          );
      await store([_bank('k1', 27, -6700, 'CB SNCF CONNECT PARIS')]);

      await container.read(addFromBankProvider)('k1');

      final all = await container
          .read(transactionRepositoryProvider)
          .watchAll(accountId: _current)
          .first;
      final added = all.singleWhere((t) => t.bankReference == 'k1');
      expect(added.source, TransactionSource.bank);
      expect(added.categoryId, 'cat-transport');
      expect(added.amount, const Money(-6700));
      expect(added.date, DateTime(2026, 11, 27));
      expect(added.accountId, _current);
      // The label is normalizeLabel's: no "CB" prefix, uppercase.
      expect(added.label, 'SNCF CONNECT PARIS');
      expect(await storedStatus(db, 'k1'), 'done');
    });

    test('no rule: Divers for an expense, Autre revenu for an income, on the '
        'account of the bank transaction', () async {
      await store([
        _bank('k1', 26, -2100, 'CB PATHE BEAUGRENELLE', account: _joint),
        _bank('k2', 26, 1850, 'VIR CPAM PARIS REMB SOINS'),
      ]);

      await container.read(addFromBankProvider)('k1');
      await container.read(addFromBankProvider)('k2');

      Future<Transaction> byRef(String ref) async =>
          (await container.read(transactionRepositoryProvider).watchAll().first)
              .singleWhere((t) => t.bankReference == ref);
      final expense = await byRef('k1');
      expect(expense.categoryId, 'cat-misc');
      expect(expense.accountId, _joint);
      expect((await byRef('k2')).categoryId, 'cat-other-income');
    });

    test('refused when the transaction is already linked: typed error, '
        'nothing written', () async {
      await addEntries([
        _entry(
          'e1',
          25,
          -4500,
          source: TransactionSource.matched,
          bankReference: 'k1',
        ),
      ]);
      await store(
        [_bank('k1', 25, -4500, 'CB SUMUP *LE PETIT BIS')],
        done: ['k1'],
      );
      final before = await snapshot(db);

      await expectLater(
        container.read(addFromBankProvider)('k1'),
        throwsA(isA<BankAlreadyLinked>()),
      );

      expect(await snapshot(db), before);
    });

    test('undo restores the exact state of before', () async {
      await store([_bank('k1', 27, -6700, 'CB SNCF CONNECT PARIS')]);
      final before = await snapshot(db);

      final undo = await container.read(addFromBankProvider)('k1');
      expect(await snapshot(db), isNot(before));
      await undo();

      expect(await snapshot(db), before);
    });
  });
}
