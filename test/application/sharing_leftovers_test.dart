import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/operations/operations_list.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

final _materialize = Provider(
  (ref) =>
      (DateTime day) => materializeDueOccurrences(ref, day),
);

ScheduledPayment _rent(
  String id,
  String account, {
  required DateTime start,
  int cents = -80000,
  String label = 'Loyer',
  IntervalUnit unit = IntervalUnit.month,
}) => ScheduledPayment(
  id: id,
  accountId: account,
  amount: Money(cents),
  label: label,
  kind: ScheduledPaymentKind.bill,
  recurrence: Recurrence(
    start: start,
    interval: Interval(1, unit),
    end: const RecurrenceEnd.never(),
  ),
  materializedThrough: DateTime(2026, 11, 26),
);

void main() {
  group('reuniting the scheduled payments', () {
    test('the same rent scheduled on both phones is one payment, created once '
        'when due', () async {
      final t = await TwoPhones.create();
      await t.a.upsertPayment(
        _rent('a-rent', 'a-joint', start: DateTime(2026, 1, 5)),
      );
      // Entered later, under another name: the same due dates from now on.
      await t.b.upsertPayment(
        _rent(
          'b-rent',
          'b-joint',
          start: DateTime(2026, 9, 5),
          label: 'Loyer appart',
        ),
      );
      await t.b.container
          .read(transactionRepositoryProvider)
          .add(
            Transaction(
              id: 'b-november',
              accountId: 'b-joint',
              date: DateTime(2026, 11, 5),
              amount: const Money(-80000),
              label: 'Loyer appart',
              source: TransactionSource.manual,
              scheduledPaymentId: 'b-rent',
            ),
          );

      await t.pair();
      await t.a.sync();

      expect((await t.a.payments()).single.id, 'a-rent');
      expect((await t.b.payments()).single.id, 'a-rent');
      expect((await t.a.op('b-november'))!.scheduledPaymentId, 'a-rent');
      expect((await t.b.op('b-november'))!.scheduledPaymentId, 'a-rent');

      for (final phone in [t.a, t.b]) {
        phone.clock.value = DateTime(2026, 12, 5, 9);
        await phone.container.read(_materialize)(DateTime(2026, 12, 5));
      }
      await t.a.sync();
      expect(await t.a.ops(), hasLength(2));
      await t.expectSame();
    });

    for (final (what, other) in [
      (
        'another amount',
        _rent('b-p', 'b-joint', start: DateTime(2026, 1, 5), cents: -80100),
      ),
      ('another due day', _rent('b-p', 'b-joint', start: DateTime(2026, 1, 6))),
      (
        'another rhythm',
        _rent(
          'b-p',
          'b-joint',
          start: DateTime(2026, 1, 5),
          unit: IntervalUnit.week,
        ),
      ),
    ]) {
      test('$what: both payments stay', () async {
        final t = await TwoPhones.create();
        await t.a.upsertPayment(
          _rent('a-rent', 'a-joint', start: DateTime(2026, 1, 5)),
        );
        await t.b.upsertPayment(other);

        await t.pair();

        for (final phone in [t.a, t.b]) {
          expect(
            {for (final p in await phone.payments()) p.id},
            {'a-rent', 'b-p'},
          );
        }
      });
    }

    test('two identical payments of one phone stay two', () async {
      final t = await TwoPhones.create();
      await t.a.upsertPayment(
        _rent('a-rent', 'a-joint', start: DateTime(2026, 1, 5)),
      );
      for (final id in ['b-1', 'b-2']) {
        await t.b.upsertPayment(
          _rent(id, 'b-joint', start: DateTime(2026, 1, 5)),
        );
      }

      await t.pair();

      expect(await t.a.payments(), hasLength(2));
      expect(await t.b.payments(), hasLength(2));
    });
  });

  group('a transfer from an account that is not shared', () {
    Future<(TwoPhones, Transaction)> received() async {
      final t = await TwoPhones.create();
      await t.a.addAccount(id: 'a-perso', name: 'Perso');
      await addTransfer(
        repository: t.a.container.read(transactionRepositoryProvider),
        clock: t.a.clock,
        fromAccountId: 'a-perso',
        toAccountId: 'a-joint',
        amount: const Money(20000),
        label: 'Virement',
      );
      await t.pair();
      return (t, (await t.b.ops()).single);
    }

    test('shows in the operations of the phone that has no other account, '
        'and once on the other one', () async {
      final (t, movement) = await received();
      Future<List<OperationRow>> rows(Phone phone, OperationType type) async =>
          [
            for (final d in buildOperations(
              transactions: await phone.allOps(),
              categories: await phone.categories(),
              filter: OperationsFilter(month: DateTime(2026, 11), type: type),
            ).days)
              ...d.rows,
          ];

      expect((await rows(t.b, OperationType.all)).single.id, movement.id);
      expect((await rows(t.b, OperationType.transfer)).single.id, movement.id);
      expect(await rows(t.b, OperationType.income), isEmpty);
      expect(await rows(t.a, OperationType.all), hasLength(1));
    });

    test('once the share is over, it can be changed and deleted', () async {
      final (t, movement) = await received();
      await t.b.sharing.stop();
      final repository = t.b.container.read(transactionRepositoryProvider);

      await updateTransaction(
        repository: repository,
        transaction: Transaction(
          id: movement.id,
          accountId: movement.accountId,
          date: DateTime(2026, 11, 2),
          amount: const Money(15000),
          label: movement.label,
          source: movement.source,
          transferId: movement.transferId,
        ),
        overrideShared: true,
      );
      expect((await t.b.op(movement.id))!.amount, const Money(15000));

      await deleteTransaction(
        repository: repository,
        id: movement.id,
        overrideShared: true,
      );
      expect(await t.b.op(movement.id), isNull);
    });
  });
}
