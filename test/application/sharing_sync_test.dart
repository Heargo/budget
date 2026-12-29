import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

final _materialize = Provider(
  (ref) =>
      (DateTime day) => materializeDueOccurrences(ref, day),
);

/// A weekly payment of the joint account, from 30 November.
ScheduledPayment _basket({
  String accountId = 'a-joint',
  DateTime? materializedThrough,
  ({DateTime from, DateTime to})? shift,
  bool active = true,
}) => ScheduledPayment(
  id: 'sp-basket',
  accountId: accountId,
  amount: const Money(-3200),
  categoryId: 'a-cat-food',
  label: 'Panier bio',
  kind: ScheduledPaymentKind.bill,
  recurrence: Recurrence(
    start: DateTime(2026, 11, 30),
    interval: const Interval(1, IntervalUnit.week),
    end: const RecurrenceEnd.never(),
  ),
  materializedThrough: materializedThrough,
  shift: shift,
  active: active,
  personId: leaId,
);

/// Paired, with one operation `a-x` (-30,00, « Marché ») known by both.
Future<TwoPhones> _paired() async {
  final t = await TwoPhones.create();
  await t.a.add(
    'a-x',
    -3000,
    account: 'a-joint',
    label: 'Marché',
    category: 'a-cat-food',
    person: hugoId,
  );
  await t.pair();
  return t;
}

void main() {
  group('plain changes', () {
    test('an expense entered on A shows on B with the same date, amount, '
        'person and category ; the balances are equal', () async {
      final t = await _paired();
      await t.a.add(
        'a-new',
        -4250,
        day: 26,
        label: 'Boulangerie',
        category: 'a-cat-food',
        person: leaId,
      );

      expect(await t.a.sync(), SyncOutcome.done);

      final op = (await t.b.op('a-new'))!;
      expect(op.accountId, 'b-joint');
      expect(op.date, DateTime(2026, 11, 26));
      expect(op.amount, const Money(-4250));
      expect(op.label, 'Boulangerie');
      expect(op.personId, leaId);
      expect(op.categoryId, 'b-cat-food');
      expect(await t.a.balance('a-joint'), 92750);
      expect(await t.b.balance('b-joint'), 92750);
    });

    test('either phone can start: B receives the changes of A and sends its '
        'own', () async {
      final t = await _paired();
      await t.a.add('a-new', -100);
      await t.b.add('b-new', -200);

      expect(await t.b.sync(), SyncOutcome.done);

      expect(await t.a.ops(), hasLength(3));
      await t.expectSame();
    });

    test(
      'label changed on A and category on B: both kept, no question',
      () async {
        final t = await _paired();
        await t.a.addCategory('a-cat-fun', 'Loisirs');
        await t.b.addCategory('b-cat-fun', 'Loisirs');
        await t.a.edit('a-x', label: 'Marché du samedi');
        await t.b.edit('a-x', category: 'b-cat-fun');

        await t.a.sync();

        expect((await t.a.op('a-x'))!.categoryId, 'a-cat-fun');
        expect((await t.a.op('a-x'))!.label, 'Marché du samedi');
        expect((await t.b.op('a-x'))!.label, 'Marché du samedi');
        expect((await t.b.op('a-x'))!.categoryId, 'b-cat-fun');
        await t.expectSame();
      },
    );

    test('a deletion alone removes the operation from both, without a '
        'question', () async {
      final t = await _paired();
      await t.b.remove('a-x');

      await t.a.sync();

      expect(await t.a.op('a-x'), isNull);
      expect(await t.b.op('a-x'), isNull);
      await t.expectSame();
    });

    test('the settings of the account follow, the colour aside', () async {
      final t = await _paired();
      await t.b.db.customStatement(
        "UPDATE accounts SET name = 'Chez nous', monthly_budget = 150000 "
        "WHERE id = 'b-joint'",
      );

      await t.a.sync();

      final a = await t.a.account('a-joint');
      expect(a.name, 'Chez nous');
      expect(a.monthlyBudget, const Money(150000));
      await t.expectSame();
    });

    test('a scheduled payment travels with its pause and its shift', () async {
      final t = await _paired();
      await t.a.upsertPayment(
        _basket(
          active: false,
          shift: (from: DateTime(2026, 11, 30), to: DateTime(2026, 12, 2)),
        ),
      );

      await t.a.sync();

      final p = (await t.b.payments()).single;
      expect(p.id, 'sp-basket');
      expect(p.accountId, 'b-joint');
      expect(p.categoryId, 'b-cat-food');
      expect(p.amount, const Money(-3200));
      expect(p.personId, leaId);
      expect(p.active, isFalse);
      expect(p.shift?.from, DateTime(2026, 11, 30));
      expect(p.shift?.to, DateTime(2026, 12, 2));
    });

    test('unreachable: nothing is lost, the changes are counted and leave at '
        'the next sync', () async {
      final t = await _paired();
      expect((await t.a.state()).pending, 0);
      t.net.disconnect();
      await t.a.add('a-1', -100);
      await t.a.add('a-2', -200);

      expect(await t.a.sync(), SyncOutcome.unreachable);
      expect((await t.a.state()).pending, 2);
      expect(await t.b.ops(), hasLength(1));

      t.net.heal();
      expect(await t.a.sync(), SyncOutcome.done);
      expect((await t.a.state()).pending, 0);
      expect(await t.b.ops(), hasLength(3));
    });

    test(
      'a restart keeps the share: a new session resumes and syncs',
      () async {
        final t = await _paired();
        await t.net.a.stop();
        t.net.a.responder = null;
        await t.b.add('b-1', -100);
        expect(await t.b.sync(), SyncOutcome.unreachable);
        t.a.container.invalidate(sharingProvider);

        await t.a.sharing.resume();

        expect(t.net.a.running, isTrue);
        expect(await t.b.sync(), SyncOutcome.done);
        expect(await t.a.op('b-1'), isNotNull);
      },
    );
  });

  group('disagreements', () {
    Future<TwoPhones> conflict() async {
      final t = await _paired();
      await t.a.edit('a-x', cents: -3100);
      await t.b.edit('a-x', cents: -3500);
      await t.a.sync();
      return t;
    }

    test('amount changed on both: one question on each phone, each keeps its '
        'value', () async {
      final t = await conflict();

      for (final phone in [t.a, t.b]) {
        final open = (await phone.state()).disagreements;
        expect(open.map((d) => d.recordId), ['a-x']);
        expect(open.single.mineDeleted, isFalse);
        expect(open.single.theirsDeleted, isFalse);
      }
      expect((await t.a.op('a-x'))!.amount, const Money(-3100));
      expect((await t.b.op('a-x'))!.amount, const Money(-3500));

      // Another sync neither settles nor doubles it.
      await t.b.sync();
      expect((await t.a.state()).disagreements, hasLength(1));
      expect((await t.b.state()).disagreements, hasLength(1));
      expect((await t.a.op('a-x'))!.amount, const Money(-3100));
      expect((await t.b.op('a-x'))!.amount, const Money(-3500));
    });

    test('the other fields still merge while the question is open', () async {
      final t = await conflict();
      await t.a.edit('a-x', label: 'Marché bio');

      await t.a.sync();

      expect((await t.b.op('a-x'))!.label, 'Marché bio');
      expect((await t.b.op('a-x'))!.amount, const Money(-3500));
    });

    for (final (keepMine, cents) in [(true, -3100), (false, -3500)]) {
      test('choosing on A (keepMine: $keepMine) settles both phones', () async {
        final t = await conflict();
        final open = (await t.a.state()).disagreements.single;

        await t.a.sharing.settle(open.id, keepMine: keepMine);
        await t.a.sync();

        expect((await t.a.op('a-x'))!.amount.cents, cents);
        expect((await t.b.op('a-x'))!.amount.cents, cents);
        await t.expectSame();
        await t.b.sync();
        await t.expectSame();
      });
    }

    test('two contrary choices: the most recent one wins', () async {
      final t = await conflict();
      t.net.disconnect();
      t.a.clock.value = DateTime(2026, 11, 27, 11);
      await t.a.sharing.settle(
        (await t.a.state()).disagreements.single.id,
        keepMine: true,
      );
      t.b.clock.value = DateTime(2026, 11, 27, 12);
      await t.b.sharing.settle(
        (await t.b.state()).disagreements.single.id,
        keepMine: true,
      );
      t.net.heal();

      await t.a.sync();
      await t.a.sync();

      expect((await t.a.op('a-x'))!.amount, const Money(-3500));
      expect((await t.b.op('a-x'))!.amount, const Money(-3500));
      await t.expectSame();
    });

    for (final (keepDeletion, matcher) in [
      (true, isNull),
      (false, isNotNull),
    ]) {
      test('deleted on A, changed on B: the question is asked, and keeping '
          'the deletion ($keepDeletion) settles both', () async {
        final t = await _paired();
        await t.a.remove('a-x');
        await t.b.edit('a-x', cents: -3500);

        await t.a.sync();

        final onA = (await t.a.state()).disagreements.single;
        final onB = (await t.b.state()).disagreements.single;
        expect(onA.recordId, 'a-x');
        expect((onA.mineDeleted, onA.theirsDeleted), (true, false));
        expect((onB.mineDeleted, onB.theirsDeleted), (false, true));
        expect(await t.a.op('a-x'), isNull);
        expect((await t.b.op('a-x'))!.amount, const Money(-3500));

        await t.a.sharing.settle(onA.id, keepMine: keepDeletion);
        await t.a.sync();

        expect(await t.a.op('a-x'), matcher);
        expect(await t.b.op('a-x'), matcher);
        await t.expectSame();
      });
    }
  });

  group('scheduled payments', () {
    Future<TwoPhones> withBasket() async {
      final t = await _paired();
      await t.a.upsertPayment(_basket());
      await t.a.sync();
      return t;
    }

    test('an occurrence created on both phones offline is one operation after '
        'the sync', () async {
      final t = await withBasket();
      t.net.disconnect();
      for (final phone in [t.a, t.b]) {
        phone.clock.value = DateTime(2026, 11, 30, 9);
        await phone.container.read(_materialize)(DateTime(2026, 11, 30));
      }
      t.net.heal();

      await t.a.sync();

      expect(await t.a.ops(), hasLength(2));
      expect(await t.b.ops(), hasLength(2));
      expect(await t.a.balance('a-joint'), 100000 - 3000 - 3200);
      expect(await t.b.balance('b-joint'), 100000 - 3000 - 3200);
      await t.expectSame();
    });

    test('materializedThrough takes the latest date and the shift follows '
        'it, without a question', () async {
      final t = await withBasket();
      await t.a.upsertPayment(
        _basket(
          materializedThrough: DateTime(2026, 11, 30),
          shift: (from: DateTime(2026, 12, 7), to: DateTime(2026, 12, 9)),
        ),
      );
      final onB = (await t.b.payments()).single;
      await t.b.upsertPayment(
        onB.copyWith(
          materializedThrough: DateTime(2026, 12, 14),
          shift: (from: DateTime(2026, 12, 21), to: DateTime(2026, 12, 22)),
        ),
      );

      await t.a.sync();

      for (final phone in [t.a, t.b]) {
        final p = (await phone.payments()).single;
        expect(p.materializedThrough, DateTime(2026, 12, 14));
        expect(p.shift?.from, DateTime(2026, 12, 21));
        expect(p.shift?.to, DateTime(2026, 12, 22));
      }
      await t.expectSame();
    });
  });

  group('transfer with an account that is not shared', () {
    Future<TwoPhones> withTransfer() async {
      final t = await _paired();
      await t.a.addAccount(id: 'a-perso', name: 'Perso');
      await addTransfer(
        repository: t.a.container.read(transactionRepositoryProvider),
        clock: t.a.clock,
        fromAccountId: 'a-perso',
        toAccountId: 'a-joint',
        amount: const Money(20000),
        label: 'Virement → Maison commune',
        personId: hugoId,
      );
      await t.a.sync();
      return t;
    }

    test('only the movement of the joint account arrives, with its '
        'transferId and nothing facing it', () async {
      final t = await withTransfer();

      final movement = (await t.b.ops()).singleWhere(
        (o) => o.amount == const Money(20000),
      );
      expect(movement.transferId, isNotNull);
      expect(
        (await t.b.allOps()).where((o) => o.transferId != null),
        hasLength(1),
      );
      expect(await t.b.balance('b-joint'), 117000);
    });

    test('person and label changed on B reach A, the other movement is '
        'untouched in amount and date', () async {
      final t = await withTransfer();
      final id = (await t.b.ops()).firstWhere((o) => o.transferId != null).id;

      await t.b.edit(id, label: 'Loyer', person: leaId);
      await t.b.sync();

      final onA = (await t.a.op(id))!;
      expect(onA.label, 'Loyer');
      expect(onA.personId, leaId);
      expect(onA.amount, const Money(20000));
    });

    test('B cannot change its amount or date, nor delete it', () async {
      final t = await withTransfer();
      final movement = (await t.b.ops()).firstWhere(
        (o) => o.transferId != null,
      );
      final repository = t.b.container.read(transactionRepositoryProvider);

      await expectLater(
        updateTransaction(
          repository: repository,
          transaction: Transaction(
            id: movement.id,
            accountId: movement.accountId,
            date: DateTime(2026, 11, 2),
            amount: const Money(1),
            label: movement.label,
            source: movement.source,
            transferId: movement.transferId,
            personId: movement.personId,
          ),
        ),
        throwsA(isA<BudgetError>()),
      );
      try {
        await deleteTransaction(repository: repository, id: movement.id);
      } on BudgetError {
        // Refusing loudly or ignoring are both fine.
      }

      final after = (await t.b.op(movement.id))!;
      expect(after.amount, movement.amount);
      expect(after.date, movement.date);
    });

    test(
      'whatever B writes, A keeps both movements, their amount and date',
      () async {
        final t = await withTransfer();
        final id = (await t.b.ops()).firstWhere((o) => o.transferId != null).id;
        final before = await t.a.ops('a-perso');

        await t.b.edit(id, cents: 1, day: 2);
        await t.b.sync();
        await t.b.remove(id);
        await t.b.sync();

        expect((await t.a.op(id))!.amount, const Money(20000));
        expect((await t.a.op(id))!.date, DateTime(2026, 11, 27));
        final perso = await t.a.ops('a-perso');
        expect(perso.single.amount, const Money(-20000));
        expect(perso.single.date, before.single.date);
      },
    );

    test('A changes the amount, then deletes: B follows', () async {
      final t = await withTransfer();
      final movement = (await t.a.ops()).firstWhere(
        (o) => o.transferId != null,
      );
      await updateTransaction(
        repository: t.a.container.read(transactionRepositoryProvider),
        transaction: Transaction(
          id: movement.id,
          accountId: movement.accountId,
          date: movement.date,
          amount: const Money(25000),
          label: movement.label,
          source: movement.source,
          transferId: movement.transferId,
          personId: movement.personId,
        ),
      );
      await t.a.sync();
      expect((await t.b.op(movement.id))!.amount, const Money(25000));

      await deleteTransaction(
        repository: t.a.container.read(transactionRepositoryProvider),
        id: movement.id,
      );
      await t.a.sync();

      expect(await t.b.op(movement.id), isNull);
    });

    test('a scheduled transfer is materialized only by the phone that has '
        'both accounts', () async {
      final t = await _paired();
      await t.a.addAccount(id: 'a-perso', name: 'Perso');
      await t.a.upsertPayment(
        ScheduledPayment(
          id: 'sp-transfer',
          accountId: 'a-perso',
          toAccountId: 'a-joint',
          amount: const Money(-20000),
          label: 'Virement',
          kind: ScheduledPaymentKind.transfer,
          recurrence: Recurrence(
            start: DateTime(2026, 12, 1),
            interval: const Interval(1, IntervalUnit.month),
            end: const RecurrenceEnd.never(),
          ),
        ),
      );
      await t.a.sync();
      final onB = (await t.b.payments()).single;
      expect(onB.accountId, 'b-joint');
      expect(onB.toAccountId, isNull);
      expect(onB.amount.cents.abs(), 20000);

      await t.b.container.read(_materialize)(DateTime(2026, 12, 1));
      expect(await t.b.ops(), hasLength(1));

      await t.a.container.read(_materialize)(DateTime(2026, 12, 1));
      await t.a.sync();

      expect(await t.a.ops(), hasLength(2));
      expect(await t.b.ops(), hasLength(2));
      expect(await t.b.balance('b-joint'), 117000);
    });
  });
}
