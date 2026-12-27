import 'dart:convert';

import 'package:budget/application/app_log.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

/// [json] with every value (and key) equal to [from] replaced by [to].
/// Fails when [from] is nowhere: the message must hold it in clear.
Map<String, Object?> _mutate(String json, Object from, Object? to) {
  var found = 0;
  Object? walk(Object? node) {
    if (node == from) {
      found++;
      return to;
    }
    if (node is Map<String, Object?>) {
      final result = <String, Object?>{};
      for (final e in node.entries) {
        var key = e.key;
        if (key == from && to is String) {
          found++;
          key = to;
        }
        result[key] = walk(e.value);
      }
      return result;
    }
    if (node is List) return [for (final v in node) walk(v)];
    return node;
  }

  final result = walk(jsonDecode(json))! as Map<String, Object?>;
  expect(found, isPositive, reason: '$from is not in the message');
  return result;
}

void main() {
  test('no message holds the name, identifier, balance or an operation of an '
      'account that is not shared', () async {
    final t = await TwoPhones.create();
    final a = t.a;
    await a.db.customStatement(
      "UPDATE accounts SET bank_account_uid = 'uid-SECRET-joint' "
      "WHERE id = 'a-joint'",
    );
    await a.addAccount(
      id: 'acc-SECRET',
      name: 'SECRET-NAME',
      shortName: 'SECRET-SHORT',
      number: 'SECRET-9999',
      opening: 7770777,
      budget: 5550555,
      bankUid: 'uid-SECRET',
    );
    await a.addCategory('cat-SECRET', 'SECRET-CATEGORY');
    await a.addCategory('a-cat-food', 'Courses', budget: 6660666);
    await a.add(
      'op-SECRET',
      -8880888,
      account: 'acc-SECRET',
      label: 'SECRET-LABEL',
      category: 'cat-SECRET',
    );
    await a.upsertPayment(
      ScheduledPayment(
        id: 'sp-SECRET',
        accountId: 'acc-SECRET',
        amount: const Money(-4440444),
        label: 'SECRET-BILL',
        kind: ScheduledPaymentKind.bill,
        recurrence: Recurrence(
          start: DateTime(2026, 12, 1),
          interval: const Interval(1, IntervalUnit.month),
          end: const RecurrenceEnd.never(),
        ),
      ),
    );
    await a.db.customStatement(
      "INSERT INTO learned_rules (pattern, category_id) VALUES "
      "('SECRET-RULE*', 'a-cat-food')",
    );
    await a.container.read(bankSyncRepositoryProvider).importNew([
      BankTransaction(
        reference: 'SECRET-REF',
        accountId: 'a-joint',
        bookingDate: DateTime(2026, 11, 20),
        amount: const Money(-3330333),
        rawLabel: 'SECRET-RAW',
      ),
    ]);
    Future<void> transfer(String from, String to, String label) => addTransfer(
      repository: a.container.read(transactionRepositoryProvider),
      clock: a.clock,
      fromAccountId: from,
      toAccountId: to,
      amount: const Money(1100),
      label: label,
    );
    await transfer('acc-SECRET', 'a-joint', 'Virement → SECRET-NAME');
    await a.add(
      'a-shared',
      -987654,
      account: 'a-joint',
      label: 'Marche partage',
      category: 'a-cat-food',
    );
    await t.pair();
    await transfer('a-joint', 'acc-SECRET', 'Virement → SECRET-SHORT');
    await a.upsertPayment(
      ScheduledPayment(
        id: 'sp-transfer',
        accountId: 'acc-SECRET',
        toAccountId: 'a-joint',
        amount: const Money(-2200),
        label: 'Virement → SECRET-NAME',
        kind: ScheduledPaymentKind.transfer,
        recurrence: Recurrence(
          start: DateTime(2026, 12, 1),
          interval: const Interval(1, IntervalUnit.month),
          end: const RecurrenceEnd.never(),
        ),
      ),
    );
    await a.sync();
    await t.b.sync();

    final traffic = t.net.messages.join('\n');
    expect(traffic, contains('Marche partage'), reason: 'plain JSON expected');
    for (final secret in [
      'SECRET',
      '7770777',
      '8880888',
      '5550555',
      '6660666',
      '4440444',
      '3330333',
      // The balance of the private account.
      '1110111',
    ]) {
      expect(traffic, isNot(contains(secret)), reason: secret);
    }

    final transfers = (await t.b.ops()).where((o) => o.transferId != null);
    expect(transfers, hasLength(2));
    expect(transfers.map((o) => o.label), everyElement(anyOf('', 'Virement')));
    // A keeps its own labels.
    expect(
      (await a.ops()).where((o) => o.transferId != null).map((o) => o.label),
      unorderedEquals(['Virement → SECRET-NAME', 'Virement → SECRET-SHORT']),
    );

    for (final phone in [t.a, t.b]) {
      for (final entry
          in await phone.container.read(appLogProvider).entries()) {
        expect(entry.message, isNot(contains('Marche partage')));
        expect(entry.message, isNot(contains('9876')));
      }
    }
  });

  group('hostile messages', () {
    /// B has a private account. A has one more operation, `a-hostile`, whose
    /// request never reached B: returns that request.
    Future<(TwoPhones, String)> captured() async {
      final t = await TwoPhones.create();
      await t.b.addAccount(id: 'b-perso', name: 'Perso de Léa');
      await t.b.add('b-private', -999, account: 'b-perso', label: 'Privé');
      await t.b.upsertPayment(
        ScheduledPayment(
          id: 'sp-private',
          accountId: 'b-perso',
          amount: const Money(-100),
          label: 'Privé',
          kind: ScheduledPaymentKind.bill,
          recurrence: Recurrence(
            start: DateTime(2026, 12, 1),
            interval: const Interval(1, IntervalUnit.month),
            end: const RecurrenceEnd.never(),
          ),
        ),
      );
      await t.pair();
      await t.a.add('a-hostile', -424242, day: 19, label: 'ZZ-SENTINEL');
      t.net.cut(Cut.request);
      expect(await t.a.sync(), SyncOutcome.unreachable);
      t.net.heal();
      return (t, t.net.requests.last);
    }

    Future<void> refused(
      TwoPhones t,
      Map<String, Object?> request,
      String reason,
    ) async {
      final before = await t.b.dump();
      try {
        await t.net.b.deliver(request);
      } on Object {
        // Refusing by an error is as good as refusing by an answer.
      }
      expect(await t.b.dump(), before, reason: reason);
    }

    test('mistyped, out of bounds or aimed at another account: refused '
        'without writing anything', () async {
      final (t, request) = await captured();

      for (final (reason, from, to) in <(String, Object, Object?)>[
        ('amount as text', -424242, '-424242'),
        ('amount with decimals', -424242, -4242.42),
        ('amount out of bounds', -424242, 9000000000000000000),
        ('amount null', -424242, null),
        ('impossible date', '2026-11-19', '2026-13-45'),
        ('date as text', '2026-11-19', 'hier'),
        ('date as number', '2026-11-19', 20261119),
        ('date out of bounds', '2026-11-19', '+99999-01-01'),
        ('label as number', 'ZZ-SENTINEL', 12),
        ('label too large', 'ZZ-SENTINEL', 'x' * 1000000),
        ('id of an operation of another account', 'a-hostile', 'b-private'),
        ('id as a list', 'a-hostile', <Object?>['a-hostile']),
      ]) {
        await refused(t, _mutate(request, from, to), reason);
      }
      await refused(t, {}, 'empty message');
      await refused(t, {'version': 'x', 'state': 12}, 'garbage');

      // The untouched request is accepted: the refusals above are not those
      // of a message B would ignore anyway.
      await t.net.b.deliver(jsonDecode(request) as Map<String, Object?>);
      expect((await t.b.op('a-hostile'))?.amount, const Money(-424242));
      expect((await t.b.op('b-private'))!.accountId, 'b-perso');
    });

    test(
      'a scheduled payment bearing the id of a private one is refused',
      () async {
        final (t, _) = await captured();
        await t.a.upsertPayment(
          ScheduledPayment(
            id: 'sp-hostile',
            accountId: 'a-joint',
            amount: const Money(-500),
            label: 'Panier',
            kind: ScheduledPaymentKind.bill,
            recurrence: Recurrence(
              start: DateTime(2026, 12, 1),
              interval: const Interval(1, IntervalUnit.month),
              end: const RecurrenceEnd.never(),
            ),
          ),
        );
        t.net.cut(Cut.request);
        await t.a.sync();
        t.net.heal();

        await refused(
          t,
          _mutate(t.net.requests.last, 'sp-hostile', 'sp-private'),
          'private payment',
        );
      },
    );

    test('a bad response is not written by the initiator', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await t.b.add('b-hostile', -434343, day: 18);
      final before = await t.a.dump();
      var tampered = 0;
      t.net.tamperResponse = (response) {
        final json = jsonEncode(response);
        if (!json.contains('-434343')) return response;
        tampered++;
        return jsonDecode(json.replaceAll('-434343', '"beaucoup"'))
            as Map<String, Object?>;
      };

      SyncOutcome? outcome;
      try {
        outcome = await t.a.sync();
      } on Object {
        // An error is a refusal too.
      }

      expect(tampered, isPositive, reason: 'the amount travels in clear');
      expect(outcome, isNot(SyncOutcome.done));
      expect(await t.a.dump(), before);
    });

    test('a version that is not understood pauses the sync and asks for the '
        'update', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await t.b.add('b-1', -100);
      final before = await t.a.dump();
      t.net.tamperResponse = (response) => {...response, 'version': 999};

      expect(await t.a.sync(), SyncOutcome.updateRequired);
      expect(await t.a.dump(), before);
      final request = jsonDecode(t.net.requests.last) as Map<String, Object?>;
      expect(request['version'], isA<int>());
    });
  });
}
