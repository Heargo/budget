import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/domain/bank_source.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

class _Bank implements BankSource {
  _Bank(this.lines);

  final List<BankTransaction> lines;

  @override
  Future<List<String>> linkedAccountIds() async => ['b-joint'];

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async => [
    for (final l in lines)
      if (l.accountId == accountId) l,
  ];

  @override
  Future<Money?> fetchBalance(String accountId) async => null;
}

BankTransaction _line(
  String accountId,
  String reference, {
  int cents = -1280,
}) => BankTransaction(
  reference: reference,
  accountId: accountId,
  bookingDate: DateTime(2026, 11, 25),
  amount: Money(cents),
  rawLabel: 'CB PHARMACIE DU MARCHE',
);

/// Fetches [line] on [phone] and creates its operation, of id [id].
Future<void> _importAndEnter(
  Phone phone,
  BankTransaction line,
  String id,
) async {
  final sync = phone.container.read(bankSyncRepositoryProvider);
  await sync.importNew([line]);
  await phone.add(
    id,
    line.amount.cents,
    account: line.accountId,
    day: 25,
    label: line.rawLabel,
    reference: line.reference,
    source: TransactionSource.bank,
  );
  await sync.settle(line);
}

/// The bank lines of [phone] that no operation carries (« non saisie »).
Future<List<String>> _notEntered(Phone phone) async {
  phone.container.listen(bankHistoryProvider, (_, _) {});
  await pumpEventQueue();
  final items = await phone.container.read(bankHistoryProvider.future);
  return [
    for (final i in items)
      if (i.entry == null) i.bank.reference,
  ];
}

void main() {
  for (final (name, refA, refB) in [
    ('the same entry_reference', 'entry-77', 'entry-77'),
    (
      'fallback references that differ: date, amount and raw label',
      'budget-fallback:aaaa',
      'budget-fallback:bbbb',
    ),
  ]) {
    test('one transaction imported on both phones ($name) is one operation, '
        'entered on both', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await _importAndEnter(t.a, _line('a-joint', refA), 'a-bank');
      await _importAndEnter(t.b, _line('b-joint', refB), 'b-bank');

      await t.a.sync();
      await t.b.sync();

      expect((await t.a.ops()).map((o) => o.id), ['a-bank']);
      expect((await t.b.ops()).map((o) => o.id), ['a-bank']);
      expect(await _notEntered(t.a), isEmpty);
      expect(await _notEntered(t.b), isEmpty);
      await t.expectSame();
    });
  }

  test(
    'an entry typed by hand wins over the operation created by the bank',
    () async {
      final t = await TwoPhones.create();
      await t.pair();
      await _importAndEnter(t.a, _line('a-joint', 'entry-77'), 'a-bank');
      await t.b.container.read(bankSyncRepositoryProvider).importNew([
        _line('b-joint', 'entry-77'),
      ]);
      await t.b.add(
        'b-typed',
        -1280,
        label: 'Médicaments',
        reference: 'entry-77',
        source: TransactionSource.matched,
      );

      await t.a.sync();
      await t.b.sync();

      for (final phone in [t.a, t.b]) {
        final op = (await phone.ops()).single;
        expect(op.id, 'b-typed');
        expect(op.label, 'Médicaments');
      }
    },
  );

  test('the same reference with another amount stays two operations', () async {
    final t = await TwoPhones.create();
    await t.pair();
    await _importAndEnter(t.a, _line('a-joint', 'entry-77'), 'a-bank');
    await _importAndEnter(
      t.b,
      _line('b-joint', 'entry-77', cents: -999),
      'b-bank',
    );

    await t.a.sync();

    expect(await t.a.ops(), hasLength(2));
    expect(await t.b.ops(), hasLength(2));
  });

  test(
    'a pending transaction of B is handled when the operation arrives',
    () async {
      final t = await TwoPhones.create();
      await t.pair();
      final sync = t.b.container.read(bankSyncRepositoryProvider);
      await sync.importNew([_line('b-joint', 'entry-77')]);
      await _importAndEnter(t.a, _line('a-joint', 'entry-77'), 'a-bank');

      await t.a.sync();

      expect(await sync.pending(), isEmpty);
      expect(await _notEntered(t.b), isEmpty);
    },
  );

  for (final refB in ['entry-88', 'budget-fallback:bbbb']) {
    test('B fetches the bank after receiving the operation ($refB): nothing '
        '« non saisie », no second operation', () async {
      final refA = refB == 'entry-88' ? refB : 'budget-fallback:aaaa';
      final t = await TwoPhones.create(
        bOverrides: [
          bankSourceProvider.overrideWithValue(_Bank([_line('b-joint', refB)])),
        ],
      );
      await t.pair();
      await _importAndEnter(t.a, _line('a-joint', refA), 'a-bank');
      await t.a.sync();

      await t.b.container.read(runSyncProvider)();

      expect((await t.b.ops()).map((o) => o.id), ['a-bank']);
      expect(await _notEntered(t.b), isEmpty);
      expect(
        await t.b.container.read(bankSyncRepositoryProvider).pending(),
        isEmpty,
      );
      await t.a.sync();
      await t.expectSame();
    });
  }
}
