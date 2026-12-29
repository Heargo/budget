import 'package:budget/application/accounts.dart' show updateAccount;
import 'package:budget/application/sharing.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

final _updateAccount = Provider(
  (ref) =>
      (String id, AccountKind kind, int balance) => updateAccount(
        ref,
        id: id,
        kind: kind,
        currentBalance: Money(balance),
      ),
);

void main() {
  group('association', () {
    test('both phones show the same code, and after both confirm they are '
        'paired', () async {
      final t = await TwoPhones.create();
      await t.a.sharing.offer('a-joint');
      expect(t.net.a.running, isTrue);
      final incoming = t.a.sharing.pairingRequests.first;

      final mine = await t.b.sharing.join(t.net.a.invitation!);
      final theirs = await incoming;

      expect(mine.code, theirs.code);
      final confirmed = await Future.wait([
        t.a.sharing.confirm(theirs),
        t.b.sharing.confirm(mine),
      ]);
      expect(confirmed, [true, true]);
      expect(t.net.a.paired, isNotNull);
      expect(t.net.b.paired, isNotNull);
    });

    test('codes that differ, refused: nothing is stored nor sent', () async {
      final t = await TwoPhones.create();
      await t.b.add('b-1', -500, account: 'b-joint');
      t.net.codesDiffer = true;
      final beforeA = await t.a.dump();
      final beforeB = await t.b.dump();
      await t.a.sharing.offer('a-joint');
      final incoming = t.a.sharing.pairingRequests.first;
      final mine = await t.b.sharing.join(t.net.a.invitation!);
      final theirs = await incoming;
      expect(mine.code, isNot(theirs.code));

      final accepted = t.a.sharing.confirm(theirs);
      await t.b.sharing.reject(mine);

      expect(await accepted, isFalse);
      expect(t.net.messages, isEmpty);
      expect(t.net.a.paired, isNull);
      expect(t.net.b.paired, isNull);
      expect((await t.a.state()).accountId, isNull);
      expect((await t.b.state()).accountId, isNull);
      expect(await t.a.dump(), beforeA);
      expect(await t.b.dump(), beforeB);
    });

    test('nothing is exchanged before both sides confirmed', () async {
      final t = await TwoPhones.create();
      await t.a.sharing.offer('a-joint');
      final incoming = t.a.sharing.pairingRequests.first;
      final mine = await t.b.sharing.join(t.net.a.invitation!);
      await incoming;
      // Only B confirms: the future stays pending.
      final pending = t.b.sharing.confirm(mine);
      pending.ignore();

      await expectLater(
        t.b.sharing.preview(accountId: 'b-joint'),
        throwsA(anything),
      );
      expect(t.net.messages, isEmpty);
    });

    test(
      'only a joint account can be offered, and only one at a time',
      () async {
        final t = await TwoPhones.create();
        await t.a.addAccount(id: 'a-perso', name: 'Perso');
        await expectLater(t.a.sharing.offer('a-perso'), throwsA(anything));

        await t.pair();
        await t.a.addAccount(
          id: 'a-joint-2',
          name: 'Vacances',
          kind: AccountKind.joint,
        );

        await expectLater(t.a.sharing.offer('a-joint-2'), throwsA(anything));
        expect(await t.a.joint(), 'a-joint');
      },
    );

    test(
      'the joint mode cannot be turned off while the account is shared',
      () async {
        final t = await TwoPhones.create();
        await t.pair();

        await expectLater(
          t.a.container.read(_updateAccount)(
            'a-joint',
            AccountKind.current,
            100000,
          ),
          throwsA(isA<BudgetError>()),
        );

        expect((await t.a.account('a-joint')).kind, AccountKind.joint);
      },
    );
  });

  group('reuniting two histories', () {
    /// 38 operations on both, 12 only on A, 5 only on B.
    Future<TwoPhones> histories() async {
      final t = await TwoPhones.create();
      for (var i = 0; i < 38; i++) {
        final day = 1 + i % 25;
        await t.a.add('a-c$i', -1000 - i, account: 'a-joint', day: day);
        await t.b.add('b-c$i', -1000 - i, account: 'b-joint', day: day);
      }
      for (var i = 0; i < 12; i++) {
        await t.a.add('a-o$i', -5000 - i, account: 'a-joint');
      }
      for (var i = 0; i < 5; i++) {
        await t.b.add('b-o$i', -7000 - i, account: 'b-joint');
      }
      return t;
    }

    test('the summary counts them before anything is written', () async {
      final t = await histories();
      await t.associate();
      final beforeA = await t.a.dump();
      final beforeB = await t.b.dump();

      final summary = await t.b.sharing.preview(accountId: 'b-joint');

      expect((summary.merged, summary.received, summary.sent), (38, 12, 5));
      expect(await t.a.dump(), beforeA);
      expect(await t.b.dump(), beforeB);
    });

    test(
      '38 common, 12 on A and 5 on B: 55 operations on each phone',
      () async {
        final t = await histories();

        final summary = await t.pair();

        expect((summary.merged, summary.received, summary.sent), (38, 12, 5));
        expect(await t.a.ops(), hasLength(55));
        expect(await t.b.ops(), hasLength(55));
        expect(await t.a.sync(), SyncOutcome.done);
        expect(await t.a.ops(), hasLength(55));
        await t.expectSame();
        expect(await t.b.balance('b-joint'), await t.a.balance('a-joint'));
      },
    );

    test('an operation absorbs at most one of the other phone: two identical '
        'coffees of one side stay two', () async {
      final t = await TwoPhones.create();
      await t.a.add('a-1', -250, account: 'a-joint');
      await t.a.add('a-2', -250, account: 'a-joint');
      await t.b.add('b-1', -250, account: 'b-joint');

      final summary = await t.pair();

      expect((summary.merged, summary.received, summary.sent), (1, 1, 0));
      expect(await t.a.ops(), hasLength(2));
      expect(await t.b.ops(), hasLength(2));
      await t.expectSame();
    });

    test(
      'the same bank reference is the same operation whatever the date',
      () async {
        final t = await TwoPhones.create();
        await t.a.add(
          'a-1',
          -1280,
          account: 'a-joint',
          day: 24,
          reference: 'entry-1',
          source: TransactionSource.matched,
        );
        await t.b.add(
          'b-1',
          -1280,
          account: 'b-joint',
          day: 26,
          reference: 'entry-1',
          source: TransactionSource.bank,
        );

        final summary = await t.pair();

        expect(summary.merged, 1);
        expect(await t.a.ops(), hasLength(1));
        expect(await t.b.ops(), hasLength(1));
      },
    );

    test('the settings of the account come from the phone that showed the '
        'code ; colour stays local', () async {
      final t = await TwoPhones.create();

      await t.pair();

      final b = await t.b.account('b-joint');
      expect(b.name, 'Maison commune');
      expect(b.openingBalance, const Money(100000));
      expect(b.monthlyBudget, const Money(200000));
      expect(b.colorRef, const ColorRef.palette(4));
      expect(
        (await t.a.account('a-joint')).colorRef,
        const ColorRef.palette(1),
      );
      expect(await t.b.joint(), 'b-joint');
      expect(await t.a.joint(), 'a-joint');
    });

    test('B adopts the persons of A: « Moi » becomes the other person and its '
        'operations are relabelled', () async {
      final t = await TwoPhones.create();
      await t.b.add('b-mine', -100, account: 'b-joint', person: 'b-me');
      await t.b.add('b-his', -200, account: 'b-joint', person: 'b-other');

      await t.pair();

      final b = await t.b.account('b-joint');
      expect(b.myPersonId, leaId);
      expect(
        {for (final p in b.people) p.id: p.name},
        {hugoId: 'Hugo', leaId: 'Léa'},
      );
      expect((await t.a.account('a-joint')).myPersonId, hugoId);
      expect((await t.b.op('b-mine'))!.personId, leaId);
      expect((await t.b.op('b-his'))!.personId, hugoId);
      expect((await t.a.op('b-mine'))!.personId, leaId);
    });

    test('B can create the account instead of choosing one', () async {
      final t = await TwoPhones.create();
      await t.a.add('a-1', -4000, account: 'a-joint');

      await t.pair(into: null);

      final id = await t.b.joint();
      expect(id, isNot('b-joint'));
      final account = await t.b.account(id);
      expect(account.kind, AccountKind.joint);
      expect(account.name, 'Maison commune');
      expect(account.myPersonId, leaId);
      expect(await t.b.balance(id), 96000);
      expect(await t.b.ops('b-joint'), isEmpty);
    });
  });

  group('categories', () {
    test('same type and name, accents and case aside: the local category is '
        'used, on both sides', () async {
      final t = await TwoPhones.create();
      await t.a.addCategory('a-cat-health', 'Santé');
      await t.b.addCategory('b-cat-income', 'Santé', type: CategoryType.income);
      await t.b.addCategory('b-cat-health', 'SANTE');
      await t.a.add('a-1', -900, account: 'a-joint', category: 'a-cat-health');
      await t.b.add('b-1', -800, account: 'b-joint', category: 'b-cat-health');

      await t.pair();

      expect((await t.b.op('a-1'))!.categoryId, 'b-cat-health');
      expect((await t.a.op('b-1'))!.categoryId, 'a-cat-health');
      expect(await t.b.categories(), hasLength(3));
      expect(await t.a.categories(), hasLength(2));
    });

    test('an unknown category is created with its name, type, icon and '
        'colour, without the budget', () async {
      final t = await TwoPhones.create();
      await t.a.addCategory(
        'a-cat-garden',
        'Jardin',
        icon: 'heart',
        color: const ColorRef.custom(0xFF336699),
        budget: 12000,
      );
      await t.a.add('a-1', -900, account: 'a-joint', category: 'a-cat-garden');

      await t.pair();

      final created = (await t.b.categories()).singleWhere(
        (c) => c.name == 'Jardin',
      );
      expect(created.type, CategoryType.expense);
      expect(created.iconId, 'heart');
      expect(created.colorRef, const ColorRef.custom(0xFF336699));
      expect(created.monthlyBudget, isNull);
      expect((await t.b.op('a-1'))!.categoryId, created.id);
    });

    test('renaming stays local, and the association is kept', () async {
      final t = await TwoPhones.create();
      await t.a.add('a-1', -900, account: 'a-joint', category: 'a-cat-food');
      await t.pair();
      expect((await t.b.op('a-1'))!.categoryId, 'b-cat-food');

      await t.b.addCategory('b-cat-food', 'Supermarché');
      await t.a.add('a-2', -700, category: 'a-cat-food');
      await t.a.sync();

      expect((await t.b.op('a-2'))!.categoryId, 'b-cat-food');
      expect((await t.a.categories()).map((c) => c.name), ['Courses']);
      expect((await t.b.categories()).map((c) => c.name), ['Supermarché']);
      expect((await t.a.state()).disagreements, isEmpty);
    });
  });
}
