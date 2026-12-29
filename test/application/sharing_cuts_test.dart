import 'dart:math';

import 'package:budget/application/sharing.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/sharing/phone_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

/// Paired, with `a-x` (-30,00) known by both.
Future<TwoPhones> _paired() async {
  final t = await TwoPhones.create();
  await t.a.add('a-x', -3000, account: 'a-joint', label: 'Marché');
  await t.pair();
  return t;
}

void main() {
  group('lost response', () {
    /// A changes `a-x` and adds `a-new`; B merges, the response is lost.
    Future<TwoPhones> lost() async {
      final t = await _paired();
      await t.a.edit('a-x', cents: -3100);
      await t.a.add('a-new', -500);
      t.net.cut(Cut.response);
      expect(await t.a.sync(), SyncOutcome.unreachable);
      t.net.heal();
      expect((await t.b.op('a-x'))!.amount, const Money(-3100));
      return t;
    }

    for (final initiator in ['A', 'B']) {
      Phone starting(TwoPhones t) => initiator == 'A' ? t.a : t.b;

      test('then $initiator starts: no duplicate, no question', () async {
        final t = await lost();

        expect(await starting(t).sync(), SyncOutcome.done);

        expect(await t.a.ops(), hasLength(2));
        expect((await t.a.op('a-x'))!.amount, const Money(-3100));
        await t.expectSame();
      });

      test('A changed the same field again, then $initiator starts: its last '
          'value, no false disagreement', () async {
        final t = await lost();
        await t.a.edit('a-x', cents: -3200);

        await starting(t).sync();

        expect((await t.a.op('a-x'))!.amount, const Money(-3200));
        expect((await t.b.op('a-x'))!.amount, const Money(-3200));
        await t.expectSame();
      });

      test('B changed what it had received, then $initiator starts: B wins '
          'without a question', () async {
        final t = await lost();
        await t.b.edit('a-x', cents: -3300);

        await starting(t).sync();

        expect((await t.a.op('a-x'))!.amount, const Money(-3300));
        expect((await t.b.op('a-x'))!.amount, const Money(-3300));
        await t.expectSame();
      });

      test('A deleted what it had just added, then $initiator starts: gone '
          'from both', () async {
        final t = await lost();
        await t.a.remove('a-new');

        await starting(t).sync();

        expect(await t.a.op('a-new'), isNull);
        expect(await t.b.op('a-new'), isNull);
        await t.expectSame();
      });

      test('both changed the field since, then $initiator starts: a real '
          'disagreement', () async {
        final t = await lost();
        await t.a.edit('a-x', cents: -3200);
        await t.b.edit('a-x', cents: -3300);

        await starting(t).sync();

        expect((await t.a.state()).disagreements, hasLength(1));
        expect((await t.b.state()).disagreements, hasLength(1));
        expect((await t.a.op('a-x'))!.amount, const Money(-3200));
        expect((await t.b.op('a-x'))!.amount, const Money(-3300));
      });

      test('two responses lost in a row, then $initiator starts', () async {
        final t = await lost();
        await t.a.edit('a-x', cents: -3200);
        t.net.cut(Cut.response);
        await t.a.sync();
        t.net.heal();
        await t.a.edit('a-x', cents: -3400);

        await starting(t).sync();

        expect((await t.a.op('a-x'))!.amount, const Money(-3400));
        expect((await t.b.op('a-x'))!.amount, const Money(-3400));
        await t.expectSame();
      });
    }
  });

  test('cut at every step of an exchange, then resumed: identical, without '
      'duplicate nor loss', () async {
    for (final where in Cut.values) {
      for (var at = 1; at <= 3; at++) {
        for (final resumer in ['A', 'B']) {
          final t = await _paired();
          await t.a.add('a-new', -500);
          await t.b.add('b-new', -700);
          await t.a.edit('a-x', label: 'Marché couvert');
          t.net.cut(where, at: at);
          await t.a.sync();
          t.net.heal();

          await (resumer == 'A' ? t.a : t.b).sync();
          await t.a.sync();

          final reason = '$where at $at, resumed by $resumer';
          expect((await t.a.ops()).map((o) => o.id).toSet(), {
            'a-x',
            'a-new',
            'b-new',
          }, reason: reason);
          expect(await t.b.shared(), await t.a.shared(), reason: reason);
          expect((await t.a.state()).disagreements, isEmpty, reason: reason);
          expect((await t.b.state()).disagreements, isEmpty, reason: reason);
        }
      }
    }
  });

  for (final where in Cut.values) {
    test(
      'the union cut (${where.name} lost), then done again: no duplicate',
      () async {
        final t = await TwoPhones.create();
        await t.a.add('a-1', -100, account: 'a-joint');
        await t.a.add('a-2', -200, account: 'a-joint');
        await t.b.add('b-1', -100, account: 'b-joint');
        await t.b.add('b-2', -300, account: 'b-joint');
        await t.associate();
        t.net.cut(where);
        await expectLater(
          t.b.sharing.unite(accountId: 'b-joint'),
          throwsA(isA<PhoneUnreachable>()),
        );
        t.net.heal();

        await t.b.sharing.unite(accountId: 'b-joint');
        await t.a.sync();

        expect(await t.a.ops(), hasLength(3));
        expect(await t.b.ops(), hasLength(3));
        await t.expectSame();
      },
    );
  }

  test('changes made while the exchange is running are not lost', () async {
    final t = await _paired();
    await t.a.add('a-before', -100);
    await t.b.add('b-before', -200);
    t.net.duringExchange = () async {
      await t.a.add('a-during', -300);
      await t.a.edit('a-x', label: 'Pendant sur A');
      await t.b.add('b-during', -400);
    };

    await t.a.sync();
    expect((await t.a.op('a-x'))!.label, 'Pendant sur A');
    expect(await t.a.op('a-during'), isNotNull);
    await t.a.sync();

    expect((await t.a.ops()).map((o) => o.id).toSet(), {
      'a-x',
      'a-before',
      'b-before',
      'a-during',
      'b-during',
    });
    expect((await t.b.op('a-x'))!.label, 'Pendant sur A');
    await t.expectSame();
  });

  test(
    'random changes, deletions, cuts and initiators (fixed seed): after two '
    'clean syncs the shared states are equal, open disagreements aside',
    () async {
      final random = Random(20261227);
      for (var run = 0; run < 8; run++) {
        final t = await _paired();
        final added = <String>{};
        final deleted = <String>{};
        var next = 0;

        for (var round = 0; round < 10; round++) {
          for (final (phone, name) in [(t.a, 'a'), (t.b, 'b')]) {
            for (var i = random.nextInt(3); i > 0; i--) {
              final ops = await phone.ops();
              final kind = ops.isEmpty ? 0 : random.nextInt(5);
              if (kind == 0) {
                final id = '$name-r${next++}';
                added.add(id);
                await phone.add(id, -100 - next);
                continue;
              }
              final id = ops[random.nextInt(ops.length)].id;
              switch (kind) {
                case 1:
                  await phone.edit(id, label: 'label ${next++}');
                case 2:
                  await phone.edit(id, cents: -1000 - next++);
                case 3:
                  await phone.edit(
                    id,
                    person: random.nextBool() ? hugoId : leaId,
                  );
                case 4:
                  deleted.add(id);
                  await phone.remove(id);
              }
            }
          }
          final initiator = random.nextBool() ? t.a : t.b;
          if (random.nextInt(4) == 0) {
            final open = (await initiator.state()).disagreements;
            if (open.isNotEmpty) {
              await initiator.sharing.settle(
                open[random.nextInt(open.length)].id,
                keepMine: random.nextBool(),
              );
            }
          }
          if (random.nextBool()) {
            t.net.cut(Cut.values[random.nextInt(2)], at: 1 + random.nextInt(2));
          }
          await initiator.sync();
          t.net.heal();
        }

        expect(await t.a.sync(), SyncOutcome.done, reason: 'run $run');
        expect(await t.b.sync(), SyncOutcome.done, reason: 'run $run');

        final open = {
          for (final phone in [t.a, t.b])
            for (final d in (await phone.state()).disagreements) d.recordId,
        };
        final a = await t.a.shared()
          ..removeWhere((id, _) => open.contains(id));
        final b = await t.b.shared()
          ..removeWhere((id, _) => open.contains(id));
        expect(b, a, reason: 'run $run');
        expect(
          a.keys.toSet(),
          containsAll(added.difference(deleted).difference(open)),
          reason: 'run $run: an operation nobody deleted was lost',
        );
      }
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
