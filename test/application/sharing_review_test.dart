/// The points of the review of the ticket « Synchro du compte joint entre deux
/// téléphones », at the « two phones » seam.
library;

import 'dart:async';
import 'dart:math';

import 'package:budget/application/accounts.dart';
import 'package:budget/application/backup.dart';
import 'package:budget/application/bank_links.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/data/banking/banking_mapping.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:budget/domain/sharing/phone_link.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/two_phones.dart';

final _materialize = Provider(
  (ref) =>
      (DateTime day) => materializeDueOccurrences(ref, day),
);

Future<void> _materializeOn(Phone phone, DateTime day) {
  phone.clock.value = day.add(const Duration(hours: 10));
  return phone.container.read(_materialize)(day);
}

/// A transfer between two accounts of [phone], with known identifiers
/// `<id>`, `<id>-from` and `<id>-to`.
Future<void> _transfer(
  Phone phone,
  String id, {
  required String from,
  required String to,
  int cents = 20000,
  String label = 'Virement',
  DateTime? date,
}) => phone.container
    .read(transactionRepositoryProvider)
    .addTransfer(
      transferId: id,
      fromTransactionId: '$id-from',
      toTransactionId: '$id-to',
      fromAccountId: from,
      toAccountId: to,
      amount: Money(cents),
      date: date ?? DateTime(2026, 11, 20),
      label: label,
    );

Future<void> _setReference(Phone phone, String id, String reference) async {
  final t = (await phone.op(id))!;
  await phone.container
      .read(transactionRepositoryProvider)
      .update(
        Transaction(
          id: t.id,
          accountId: t.accountId,
          date: t.date,
          amount: t.amount,
          categoryId: t.categoryId,
          label: t.label,
          source: TransactionSource.matched,
          transferId: t.transferId,
          bankReference: reference,
          personId: t.personId,
        ),
      );
}

Future<String> _export(Phone phone) async =>
    BackupCodec.encode(await exportBackup(phone.ref));

ScheduledPayment _scheduledTransfer(
  String id, {
  required String from,
  required String to,
  required int cents,
}) => ScheduledPayment(
  id: id,
  accountId: from,
  toAccountId: to,
  amount: Money(cents),
  label: 'Apport',
  kind: ScheduledPaymentKind.transfer,
  recurrence: Recurrence(
    start: DateTime(2026, 12, 5),
    interval: const Interval(1, IntervalUnit.month),
    end: const RecurrenceEnd.never(),
  ),
  materializedThrough: DateTime(2026, 11, 26),
);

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

/// A debit of 12,80 as the import of the bank reads it: with an
/// `entry_reference` ([entry]), a `transaction_id` only ([id]) or neither.
BankTransaction _imported(String accountId, {String? entry, String? id}) =>
    mapBankTransaction({
      'entry_reference': ?entry,
      'transaction_id': ?id,
      'transaction_amount': {'currency': 'EUR', 'amount': '12.80'},
      'credit_debit_indicator': 'DBIT',
      'booking_date': '2026-11-25',
      'remittance_information': ['CB PHARMACIE DU MARCHE'],
    }, accountId: accountId)!;

/// Fetches [lines] on [phone] without entering them.
Future<void> _fetch(Phone phone, List<BankTransaction> lines) =>
    phone.container.read(bankSyncRepositoryProvider).importNew(lines);

Future<List<BankTransaction>> _pendingOf(Phone phone) =>
    phone.container.read(bankSyncRepositoryProvider).pending();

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

Future<String?> _categoryOf(Phone phone, String id) async =>
    (await phone.op(id))!.categoryId;

/// A phone's end of the fake network, whose next [start] can be held until
/// released.
class _SlowStart implements FakePhoneLink {
  _SlowStart(this.inner);

  final FakePhoneLink inner;
  Completer<void>? _gate;
  Completer<void>? _reached;

  /// Holds the next start ; completes when it is called.
  Future<void> holdNextStart() {
    _gate = Completer<void>();
    return (_reached = Completer<void>()).future;
  }

  void release() => _gate!.complete();

  @override
  Future<void> start() async {
    final reached = _reached;
    if (reached != null) {
      _reached = null;
      reached.complete();
      await _gate!.future;
    }
    await inner.start();
  }

  @override
  Future<void> stop() => inner.stop();

  @override
  String get id => inner.id;

  @override
  String get name => inner.name;

  @override
  bool get running => inner.running;

  @override
  set running(bool value) => inner.running = value;

  @override
  String? get invitation => inner.invitation;

  @override
  Future<PairingAttempt> join(String invitation) => inner.join(invitation);

  @override
  Stream<PairingAttempt> get pairingRequests => inner.pairingRequests;

  @override
  PairedPhone? get paired => inner.paired;

  @override
  Future<void> forget() => inner.forget();

  @override
  Future<Map<String, Object?>> exchange(Map<String, Object?> request) =>
      inner.exchange(request);

  @override
  set responder(
    Future<Map<String, Object?>> Function(Map<String, Object?>)? value,
  ) => inner.responder = value;

  @override
  Future<Map<String, Object?>> deliver(Map<String, Object?> request) =>
      inner.deliver(request);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Two associated phones, A's link being [_SlowStart].
Future<({FakeNetwork net, Phone a, Phone b, _SlowStart slow})>
_slowPair() async {
  final net = FakeNetwork();
  final slow = _SlowStart(net.a);
  final a = Phone(slow);
  final b = Phone(net.b);
  await a.addAccount(
    id: 'a-joint',
    name: 'Maison commune',
    kind: AccountKind.joint,
    people: const [
      Person(id: hugoId, name: 'Hugo'),
      Person(id: leaId, name: 'Léa'),
    ],
    me: hugoId,
  );
  await a.sharing.offer('a-joint');
  final incoming = a.sharing.pairingRequests.first;
  final mine = await b.sharing.join(net.a.invitation!);
  final theirs = await incoming;
  await Future.wait([a.sharing.confirm(theirs), b.sharing.confirm(mine)]);
  await b.sharing.unite();
  return (net: net, a: a, b: b, slow: slow);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('1. a transfer from each personal account, same day and amount', () {
    Future<TwoPhones> both({
      String labelB = 'Virement',
      String? reference,
    }) async {
      final t = await TwoPhones.create();
      await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
      await t.b.addAccount(id: 'b-perso', name: 'Perso Léa');
      await _transfer(t.a, 'ta', from: 'a-perso', to: 'a-joint');
      await _transfer(t.b, 'tb', from: 'b-perso', to: 'b-joint', label: labelB);
      if (reference != null) {
        await _setReference(t.a, 'ta-to', reference);
        await _setReference(t.b, 'tb-to', reference);
      }
      return t;
    }

    for (final (rule, labelB, reference) in [
      ('same date, amount and label', 'Virement', null),
      ('same date and amount', 'Apport de Léa', null),
      ('same bank reference', 'Virement', 'entry-9'),
    ]) {
      test('$rule: both movements stay, on both phones', () async {
        final t = await both(labelB: labelB, reference: reference);

        await t.associate();
        final preview = await t.b.sharing.preview(accountId: 'b-joint');
        final summary = await t.b.sharing.unite(accountId: 'b-joint');
        await t.a.sync();
        await t.b.sync();

        for (final s in [preview, summary]) {
          expect((s.merged, s.received, s.sent), (0, 1, 1));
        }
        for (final phone in [t.a, t.b]) {
          expect((await phone.ops()).map((o) => o.id).toSet(), {
            'ta-to',
            'tb-to',
          });
          // 1 000,00 + 200,00 + 200,00
          expect(await phone.balance(await phone.joint()), 140000);
        }
        await t.expectSame();
      });
    }

    test('each personal account keeps its movement, still paired with its '
        'own, and both backups can be restored', () async {
      final t = await both();

      await t.pair();
      await t.a.sync();

      for (final (phone, perso, id) in [
        (t.a, 'a-perso', 'ta'),
        (t.b, 'b-perso', 'tb'),
      ]) {
        final own = (await phone.ops(perso)).single;
        expect(
          (own.id, own.amount.cents, own.transferId),
          ('$id-from', -20000, id),
        );
        expect((await phone.op('$id-to'))?.transferId, id);
        expect(await phone.balance(perso), -20000);
      }
      for (final phone in [t.a, t.b]) {
        final json = await _export(phone);
        await restoreBackup(phone.ref, BackupCodec.decode(json));
        expect(await phone.allOps(), hasLength(3));
      }
    });

    test('an entry typed by hand on the other phone is still the same money '
        'as the transfer', () async {
      final t = await TwoPhones.create();
      await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
      await _transfer(t.a, 'ta', from: 'a-perso', to: 'a-joint');
      await t.b.add('b-typed', 20000, account: 'b-joint', label: 'Virement');

      final summary = await t.pair();

      expect((summary.merged, summary.received, summary.sent), (1, 0, 0));
      for (final phone in [t.a, t.b]) {
        expect((await phone.ops()).map((o) => o.id), ['ta-to']);
      }
    });
  });

  group('2. a transfer with one movement only in a backup', () {
    String backup(List<(int, String, int)> legs) => editedBackupJson((json) {
      final transactions = json['transactions'] as List<dynamic>;
      for (final (index, account, cents) in legs) {
        (transactions[index] as Map<String, dynamic>)
          ..['transferId'] = 'trf-x'
          ..['accountId'] = account
          ..['amountCents'] = cents
          ..['categoryId'] = null;
      }
    });

    test('is valid on a current account', () {
      final data = BackupCodec.decode(backup([(0, 'acc-current', -20000)]));

      expect(
        data.transactions.where((t) => t['transferId'] == 'trf-x'),
        hasLength(1),
      );
    });

    test('two movements that cancel out are valid', () {
      BackupCodec.decode(
        backup([(0, 'acc-current', -20000), (1, 'acc-joint', 20000)]),
      );
    });

    test('three movements are refused', () {
      expect(
        () => BackupCodec.decode(
          backup([
            (0, 'acc-current', -20000),
            (1, 'acc-joint', 20000),
            (2, 'acc-joint', 0),
          ]),
        ),
        throwsA(isA<IncompleteTransfer>()),
      );
    });

    test('after the share, the joint account becomes a current account: the '
        'backup of the phone is restored with the movement', () async {
      final t = await TwoPhones.create();
      await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
      await _transfer(t.a, 'ta', from: 'a-perso', to: 'a-joint');
      await t.pair();
      await t.b.sharing.stop();
      await updateAccount(
        t.b.ref,
        id: 'b-joint',
        kind: AccountKind.current,
        // 1 000,00 + 200,00
        currentBalance: const Money(120000),
      );

      final json = await _export(t.b);
      await restoreBackup(t.b.ref, BackupCodec.decode(json));

      expect((await t.b.account('b-joint')).kind, AccountKind.current);
      expect((await t.b.op('ta-to'))!.amount, const Money(20000));
      expect(await t.b.balance('b-joint'), 120000);
    });
  });

  group('3. nothing leaves the phone that scanned before it accepts', () {
    Future<TwoPhones> histories({bool transfers = true}) async {
      final t = await TwoPhones.create();
      await t.a.add('a-common', -1000, account: 'a-joint', label: 'Pain');
      await t.a.add('a-only', -2000, account: 'a-joint', day: 21);
      await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
      await t.b.addCategory('b-secret-cat', 'Secretcat');
      await t.b.add('b-common', -1000, account: 'b-joint', label: 'Pain');
      await t.b.add(
        'b-secret-1',
        -4242,
        account: 'b-joint',
        day: 17,
        label: 'SECRET-LABEL-1',
        category: 'b-secret-cat',
        person: 'b-me',
      );
      await t.b.add(
        'b-secret-2',
        -373,
        account: 'b-joint',
        day: 17,
        label: 'SECRET-LABEL-2',
      );
      await t.b.addAccount(id: 'b-perso', name: 'Perso Léa');
      if (transfers) {
        await _transfer(t.a, 'ta', from: 'a-perso', to: 'a-joint');
        await _transfer(t.b, 'tb', from: 'b-perso', to: 'b-joint');
      }
      return t;
    }

    test('the preview sends nothing of the chosen account', () async {
      final t = await histories();
      await t.associate();

      await t.b.sharing.preview(accountId: 'b-joint');

      final sent = t.net.messages.join('\n');
      for (final secret in [
        'SECRET-LABEL',
        'b-secret',
        'Secretcat',
        'b-common',
        'tb-to',
        'Joint de Léa',
        'b-me',
        'b-other',
        'Moi-même',
        '-4242',
        '-373',
        '2026-11-17',
        'b-joint',
        'b-perso',
      ]) {
        expect(sent, isNot(contains(secret)), reason: secret);
      }
    });

    test('the summary computed here is the one of the union, and the preview '
        'writes nothing', () async {
      final t = await histories(transfers: false);
      await t.associate();
      final before = (await t.a.dump(), await t.b.dump());

      final preview = await t.b.sharing.preview(accountId: 'b-joint');

      expect((await t.a.dump(), await t.b.dump()), before);
      expect((preview.merged, preview.received, preview.sent), (1, 1, 2));
      expect(preview.accountName, 'Maison commune');
      expect(preview.otherName, 'Hugo');
      final union = await t.b.sharing.unite(accountId: 'b-joint');
      expect((union.merged, union.received, union.sent), (1, 1, 2));
      expect(await t.b.ops(), hasLength(4));
    });

    test('the preview of a new account counts what it receives', () async {
      final t = await histories(transfers: false);
      await t.associate();

      final preview = await t.b.sharing.preview();

      expect((preview.merged, preview.received, preview.sent), (0, 2, 0));
    });
  });

  group('5. a bank transaction linked to an operation both already know', () {
    for (final (name, refA, refB) in [
      ('the same entry_reference', 'entry-88', 'entry-88'),
      (
        'fallback references: date, amount and raw label',
        'budget-fallback:aaaa',
        'budget-fallback:bbbb',
      ),
    ]) {
      for (final starting in ['A', 'B']) {
        test('$name, $starting starts: the operation B creates from it does '
            'not make a second one', () async {
          final t = await TwoPhones.create();
          await t.a.add(
            'a-x',
            -1280,
            account: 'a-joint',
            day: 24,
            label: 'Pharmacie',
          );
          await t.pair();
          await t.a.sync();
          // Each fetches the bank before the next sync.
          await t.a.container.read(bankSyncRepositoryProvider).importNew([
            _line('a-joint', refA),
          ]);
          await linkBankTransaction(t.a.ref, refA, 'a-x');
          await _importAndEnter(t.b, _line('b-joint', refB), 'b-new');

          await (starting == 'A' ? t.a : t.b).sync();
          await t.a.sync();
          await t.b.sync();

          for (final phone in [t.a, t.b]) {
            final op = (await phone.ops()).single;
            expect((op.id, op.label), ('a-x', 'Pharmacie'));
            expect(await phone.balance(await phone.joint()), 98720);
            expect(
              await phone.container.read(bankSyncRepositoryProvider).pending(),
              isEmpty,
            );
          }
          await t.expectSame();
        });
      }
    }

    test('another reference of the same amount is another operation', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await _importAndEnter(t.a, _line('a-joint', 'entry-88'), 'a-bank');
      await t.a.sync();
      await _importAndEnter(t.b, _line('b-joint', 'entry-89'), 'b-new');

      await t.a.sync();

      expect(await t.a.ops(), hasLength(2));
      expect(await t.b.ops(), hasLength(2));
    });
  });

  group(
    '7. a scheduled transfer whose other account is on the other phone',
    () {
      /// A schedules `sp-in` (200,00 to the joint account) and `sp-out` (50,00
      /// from it) with its own account ; B has them without that account.
      Future<TwoPhones> scheduled() async {
        final t = await TwoPhones.create();
        await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
        await t.a.upsertPayment(
          _scheduledTransfer(
            'sp-in',
            from: 'a-perso',
            to: 'a-joint',
            cents: -20000,
          ),
        );
        await t.a.upsertPayment(
          _scheduledTransfer(
            'sp-out',
            from: 'a-joint',
            to: 'a-perso',
            cents: -5000,
          ),
        );
        await t.pair();
        return t;
      }

      test('is left to the other phone while the account is shared', () async {
        final t = await scheduled();

        await _materializeOn(t.b, DateTime(2026, 12, 5));

        expect(await t.b.ops(), isEmpty);
      });

      test('after the share, is made as one signed movement, once', () async {
        final t = await scheduled();
        await t.b.sharing.stop();

        await _materializeOn(t.b, DateTime(2026, 12, 5));
        await _materializeOn(t.b, DateTime(2026, 12, 6));

        final made = await t.b.ops('b-joint');
        expect(
          {for (final o in made) (o.scheduledPaymentId, o.amount.cents)},
          {('sp-in', 20000), ('sp-out', -5000)},
        );
        expect(made, hasLength(2));
        expect(made.every((o) => o.transferId != null), isTrue);
        expect(await t.b.allOps(), hasLength(2));
      });

      test('an occurrence already received is not made again after the '
          'share', () async {
        final t = await scheduled();
        await _materializeOn(t.a, DateTime(2026, 12, 5));
        await t.a.sync();
        await t.b.sharing.stop();

        await _materializeOn(t.b, DateTime(2026, 12, 5));

        expect(await t.b.ops('b-joint'), hasLength(2));
      });

      test('the phone with both accounts still makes both movements', () async {
        final t = await scheduled();
        await t.a.sharing.stop();

        await _materializeOn(t.a, DateTime(2026, 12, 5));

        expect(await t.a.ops('a-perso'), hasLength(2));
        expect(await t.a.ops('a-joint'), hasLength(2));
      });
    },
  );

  group('8. a category already here keeps its identifier', () {
    for (final (name, archived) in [
      ('two categories of one name', false),
      ('an archived category and its successor', true),
    ]) {
      for (final side in ['A', 'B']) {
        test('$name on $side: every operation stays in its own', () async {
          final t = await TwoPhones.create();
          final phone = side == 'A' ? t.a : t.b;
          final first = side == 'A' ? 'a-cat-food' : 'b-cat-food';
          final account = side == 'A' ? 'a-joint' : 'b-joint';
          if (archived) await archiveCategory(phone.ref, first);
          await phone.addCategory('z-cat-food', 'Courses');
          await phone.add(
            'old',
            -100,
            account: account,
            day: 1,
            category: first,
          );
          await phone.add(
            'new',
            -200,
            account: account,
            day: 2,
            category: 'z-cat-food',
          );

          await t.pair();
          await t.a.sync();
          await t.b.sync();
          await t.a.sync();

          expect(await _categoryOf(phone, 'old'), first);
          expect(await _categoryOf(phone, 'new'), 'z-cat-food');
          await t.expectSame();
        });
      }
    }

    test('an identifier known on both phones under other names: B keeps its '
        'own category for its operation', () async {
      final t = await TwoPhones.create();
      await t.a.addCategory('cat-groceries', 'Épicerie');
      await t.b.addCategory('cat-groceries', 'Marché');
      await t.b.addCategory('b-grocer', 'Épicerie');
      await t.a.add(
        'a-op',
        -100,
        account: 'a-joint',
        day: 1,
        category: 'cat-groceries',
      );
      await t.b.add(
        'b-op',
        -200,
        account: 'b-joint',
        day: 2,
        category: 'b-grocer',
      );

      await t.pair();
      await t.a.sync();
      await t.b.sync();
      await t.a.sync();

      expect(await _categoryOf(t.b, 'b-op'), 'b-grocer');
      // Known by its identifier, whatever its name here.
      expect(await _categoryOf(t.b, 'a-op'), 'cat-groceries');
      expect(await _categoryOf(t.a, 'a-op'), 'cat-groceries');
      expect((await t.a.state()).disagreements, isEmpty);
      expect((await t.b.state()).disagreements, isEmpty);
    });

    test(
      'a category changed on purpose still reaches the other phone',
      () async {
        final t = await TwoPhones.create();
        await t.a.addCategory('a-cat-home', 'Maison');
        await t.a.add('a-op', -100, account: 'a-joint', category: 'a-cat-food');
        await t.pair();
        await t.a.edit('a-op', category: 'a-cat-home');

        await t.a.sync();

        final names = {for (final c in await t.b.categories()) c.id: c.name};
        expect(names[await _categoryOf(t.b, 'a-op')], 'Maison');
      },
    );
  });

  group('9. stopping during a sync does not reopen the link', () {
    for (final (name, start) in [
      ('a sync', (Phone p) => p.sync()),
      ('a resume', (Phone p) => p.sharing.resume()),
    ]) {
      for (final stopper in ['this phone', 'the other phone']) {
        test('$stopper stops while $name is opening the link', () async {
          final t = await _slowPair();
          final reached = t.slow.holdNextStart();
          final running = start(t.a);
          await reached;

          final stopping = (stopper == 'this phone' ? t.a : t.b).sharing.stop();
          await pumpEventQueue();
          t.slow.release();
          await Future.wait<Object?>([running, stopping]);
          await pumpEventQueue();

          expect((await t.a.state()).accountId, isNull);
          expect(t.net.a.running, isFalse);
        });
      }
    }

    for (final stopper in ['this phone', 'the other phone']) {
      test(
        '$stopper stops during the exchange: the link stays closed',
        () async {
          final t = await _slowPair();
          await t.a.add('a-new', -100);
          t.net.duringExchange = () async {
            await (stopper == 'this phone' ? t.a : t.b).sharing.stop();
            await pumpEventQueue();
          };

          await t.a.sync();
          await pumpEventQueue();

          expect(t.net.a.running, isFalse);
          expect(t.net.a.paired, isNull);
        },
      );
    }
  });

  group('11. two purchases alike, each with its own entry_reference', () {
    for (final starting in ['A', 'B']) {
      for (final known in [true, false]) {
        final what = known
            ? 'one linked to an operation both know, one new'
            : 'two new ones';
        test('$what, $starting starts: both stay', () async {
          final t = await TwoPhones.create();
          if (known) {
            await t.a.add('a-1', -1280, account: 'a-joint', day: 25);
          }
          await t.pair();
          await t.a.sync();
          // The bank shows both purchases to each phone.
          await _fetch(t.a, [
            _imported('a-joint', entry: 'e-1'),
            _imported('a-joint', entry: 'e-2'),
          ]);
          await _fetch(t.b, [
            _imported('b-joint', entry: 'e-1'),
            _imported('b-joint', entry: 'e-2'),
          ]);
          if (known) {
            await linkBankTransaction(t.a.ref, 'e-1', 'a-1');
          } else {
            await _importAndEnter(
              t.a,
              _imported('a-joint', entry: 'e-1'),
              'a-1',
            );
          }
          await _importAndEnter(t.b, _imported('b-joint', entry: 'e-2'), 'b-2');

          await (starting == 'A' ? t.a : t.b).sync();
          await t.a.sync();
          await t.b.sync();

          for (final phone in [t.a, t.b]) {
            expect(
              {for (final o in await phone.ops()) (o.id, o.bankReference)},
              {('a-1', 'e-1'), ('b-2', 'e-2')},
            );
            // 1 000,00 - 2 x 12,80
            expect(await phone.balance(await phone.joint()), 97440);
            expect(await _pendingOf(phone), isEmpty);
            expect(await _notEntered(phone), isEmpty);
          }
          await t.expectSame();
        });
      }
    }

    test('the second purchase, entered on one phone only, is not marked as '
        'handled by the first', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await _importAndEnter(t.a, _imported('a-joint', entry: 'e-1'), 'a-1');
      await _fetch(t.b, [_imported('b-joint', entry: 'e-2')]);

      await t.a.sync();

      expect((await _pendingOf(t.b)).map((l) => l.reference), ['e-2']);
      expect((await t.b.ops()).map((o) => o.id), ['a-1']);
    });

    test('unknown provenance on both sides: two operations', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await _importAndEnter(t.a, _line('a-joint', 'x-1'), 'a-1');
      await _importAndEnter(t.b, _line('b-joint', 'x-2'), 'b-2');

      await t.a.sync();
      await t.b.sync();

      for (final phone in [t.a, t.b]) {
        expect((await phone.ops()).map((o) => o.id).toSet(), {'a-1', 'b-2'});
        expect(await phone.balance(await phone.joint()), 97440);
      }
    });

    for (final (what, onA, onB) in [
      (
        'a transaction_id on B',
        (entry: 'e-1', id: null),
        (entry: null, id: 't-9'),
      ),
      (
        'a transaction_id on A',
        (entry: null, id: 't-9'),
        (entry: 'e-1', id: null),
      ),
      (
        'a transaction_id on each',
        (entry: null, id: 't-8'),
        (entry: null, id: 't-9'),
      ),
      (
        'no reference at all on B',
        (entry: 'e-1', id: null),
        (entry: null, id: null),
      ),
    ]) {
      test('$what: still one operation', () async {
        final t = await TwoPhones.create();
        await t.pair();
        await _importAndEnter(
          t.a,
          _imported('a-joint', entry: onA.entry, id: onA.id),
          'a-1',
        );
        await _importAndEnter(
          t.b,
          _imported('b-joint', entry: onB.entry, id: onB.id),
          'b-2',
        );

        await t.a.sync();
        await t.b.sync();

        for (final phone in [t.a, t.b]) {
          expect((await phone.ops()).map((o) => o.id), ['a-1']);
          expect(await _pendingOf(phone), isEmpty);
        }
      });
    }
  });

  group('11. when the histories are reunited', () {
    Future<(TwoPhones, UnionSummary)> united(
      BankTransaction onA,
      BankTransaction onB,
    ) async {
      final t = await TwoPhones.create();
      await _fetch(t.a, [onA]);
      await _fetch(t.b, [onB]);
      await t.a.add(
        'a-1',
        -1280,
        account: 'a-joint',
        day: 25,
        reference: onA.reference,
      );
      await t.b.add(
        'b-2',
        -1280,
        account: 'b-joint',
        day: 25,
        reference: onB.reference,
      );
      return (t, await t.pair());
    }

    test('two purchases alike, each with its own entry_reference, stay two, '
        'and the summary says so', () async {
      final (t, summary) = await united(
        _imported('a-joint', entry: 'e-1'),
        _imported('b-joint', entry: 'e-2'),
      );
      await t.a.sync();

      expect((summary.merged, summary.received, summary.sent), (0, 1, 1));
      for (final phone in [t.a, t.b]) {
        expect((await phone.ops()).map((o) => o.id).toSet(), {'a-1', 'b-2'});
        expect(await phone.balance(await phone.joint()), 97440);
      }
    });

    test('references of unknown provenance: the same date and amount is one '
        'operation', () async {
      final (t, summary) = await united(
        _line('a-joint', 'x-1'),
        _line('b-joint', 'x-2'),
      );
      await t.a.sync();

      expect(summary.merged, 1);
      expect(await t.a.ops(), hasLength(1));
      expect(await t.b.ops(), hasLength(1));
    });
  });

  group('13. the bank cannot correct the amount of a locked movement', () {
    /// B holds `ta-to`, +200,00 from an account of A, and has fetched a line
    /// of +210,00.
    Future<TwoPhones> received() async {
      final t = await TwoPhones.create();
      await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
      await _transfer(t.a, 'ta', from: 'a-perso', to: 'a-joint');
      await t.pair();
      await _fetch(t.b, [_line('b-joint', 'e-in', cents: 21000)]);
      return t;
    }

    test('it is refused and nothing is written', () async {
      final t = await received();
      final before = await t.b.dump();

      await expectLater(
        linkBankTransaction(t.b.ref, 'e-in', 'ta-to', correctAmount: true),
        throwsA(isA<LockedTransfer>()),
      );

      expect(await t.b.dump(), before);
    });

    test('linking it while keeping its amount is allowed', () async {
      final t = await received();

      await linkBankTransaction(t.b.ref, 'e-in', 'ta-to', allowMismatch: true);

      final movement = (await t.b.op('ta-to'))!;
      expect((movement.amount.cents, movement.bankReference), (20000, 'e-in'));
    });

    test('after the share, the amount is corrected', () async {
      final t = await received();
      await t.b.sharing.stop();

      await linkBankTransaction(t.b.ref, 'e-in', 'ta-to', correctAmount: true);

      expect((await t.b.op('ta-to'))!.amount, const Money(21000));
    });

    test('an ordinary operation of the shared account is corrected', () async {
      final t = await TwoPhones.create();
      await t.pair();
      await t.b.add('b-1', -2000, account: 'b-joint');
      await _fetch(t.b, [_line('b-joint', 'e-out', cents: -2100)]);

      await linkBankTransaction(t.b.ref, 'e-out', 'b-1', correctAmount: true);

      expect((await t.b.op('b-1'))!.amount, const Money(-2100));
    });
  });

  test('random transfers with private accounts, categories, bank references, '
      'scheduled payments and cuts (fixed seed)', () async {
    for (var run = 0; run < _runs; run++) {
      await _randomRun(_seed + run);
    }
  }, timeout: const Timeout(Duration(seconds: 20)));
}

const _seed = 27122026;
const _runs = 6;

Future<String> _rows(Phone phone, String account) async => [
  for (final t in await phone.ops(account))
    '${t.id}|${t.date.day}|${t.amount.cents}|${t.label}|${t.categoryId}|'
        '${t.transferId}',
].join('\n');

/// The private account and the payments that do not touch the joint one.
Future<String> _private(Phone phone, String perso) async {
  final joint = await phone.joint();
  return [
    await _rows(phone, perso),
    for (final p in await phone.payments())
      if (p.accountId != joint && p.toAccountId != joint)
        '${p.id}|${p.amount.cents}|${p.label}',
  ].join('\n');
}

/// [Phone.shared] with each category told by its icon, which travels with it
/// while a rename stays local ; the records of [open] left out.
Future<Map<String, String>> _comparable(Phone phone, Set<String> open) async {
  final icons = {
    for (final c in await phone.categories()) c.name.toLowerCase(): c.iconId,
  };
  // The phone with both accounts stores a transfer from its source: seen from
  // the joint account, one arriving there is positive.
  final joint = await phone.joint();
  final incoming = {
    for (final p in await phone.payments())
      if (p.toAccountId == joint) 'payment:${p.id}',
  };
  return {
    for (final e in (await phone.shared()).entries)
      if (!open.contains(e.key.replaceFirst('payment:', '')))
        e.key: [
          for (final (i, part) in e.value.split('|').indexed)
            i == 0 && incoming.contains(e.key)
                ? '${int.parse(part).abs()}'
                : icons[part] ?? part,
        ].join('|'),
  };
}

Future<void> _randomRun(int seed) async {
  final random = Random(seed);
  final t = await TwoPhones.create();
  await t.a.addAccount(id: 'a-perso', name: 'Perso Hugo');
  await t.b.addAccount(id: 'b-perso', name: 'Perso Léa');
  await t.pair();
  final phones = [
    (phone: t.a, name: 'a', perso: 'a-perso'),
    (phone: t.b, name: 'b', perso: 'b-perso'),
  ];
  final added = <String>{};
  final deleted = <String>{};
  // Bank reference → the operations entered from it.
  final fromBank = <String, Set<String>>{};
  var next = 0;
  var day = DateTime(2026, 11, 2);

  for (var round = 0; round < 10; round++) {
    day = DateTime(day.year, day.month, day.day + 4);
    for (final p in phones) {
      p.phone.clock.value = day.add(Duration(hours: p.name == 'a' ? 9 : 10));
    }
    // Both fetch the same transaction of the bank, one or both enter it.
    String? reference;
    if (random.nextInt(3) == 0) reference = 'entry-$seed-${next++}';
    final bankCents = -(5000 + next);

    for (final (:phone, :name, :perso) in phones) {
      final joint = await phone.joint();
      if (reference != null && random.nextInt(4) != 0) {
        final id = '$name-bank-${next++}';
        (fromBank[reference] ??= {}).add(id);
        await _importAndEnter(
          phone,
          _line(joint, reference, cents: bankCents),
          id,
        );
      }
      for (var i = random.nextInt(4); i > 0; i--) {
        final repository = phone.container.read(transactionRepositoryProvider);
        final ops = await phone.ops();
        final expenses = [
          for (final c in await phone.categories())
            if (c.type == CategoryType.expense && !c.archived) c,
        ];
        final payments = [
          for (final s in await phone.payments())
            if (s.accountId == joint || s.toAccountId == joint) s,
        ];
        String? anyCategory() => expenses.isEmpty || random.nextBool()
            ? null
            : expenses[random.nextInt(expenses.length)].id;
        switch (random.nextInt(13)) {
          case 0:
            final id = '$name-r${next++}';
            added.add(id);
            await phone.add(id, -100 - next, category: anyCategory());
          case 1:
            final id = '$name-t${next++}';
            final incoming = random.nextBool();
            await _transfer(
              phone,
              id,
              from: incoming ? perso : joint,
              to: incoming ? joint : perso,
              cents: 1000 + next,
              date: day,
            );
            added.add(incoming ? '$id-to' : '$id-from');
          case 2 || 3:
            if (ops.isEmpty) break;
            final op = ops[random.nextInt(ops.length)];
            final legs = op.transferId == null
                ? 0
                : (await repository.getByTransferId(op.transferId!)).length;
            if (op.source != TransactionSource.manual || legs == 1) {
              // Its amount and date are fixed here.
              await phone.edit(
                op.id,
                label: 'label ${next++}',
                person: random.nextBool() ? hugoId : leaId,
              );
            } else {
              await updateTransaction(
                repository: repository,
                transaction: Transaction(
                  id: op.id,
                  accountId: op.accountId,
                  date: op.date,
                  amount: Money(
                    op.amount.cents < 0 ? -(2000 + next++) : 2000 + next++,
                  ),
                  categoryId: op.transferId == null
                      ? anyCategory() ?? op.categoryId
                      : null,
                  label: op.label,
                  source: op.source,
                  transferId: op.transferId,
                  scheduledPaymentId: op.scheduledPaymentId,
                  personId: op.personId,
                ),
              );
            }
          case 4:
            if (ops.isEmpty) break;
            final op = ops[random.nextInt(ops.length)];
            final legs = op.transferId == null
                ? 0
                : (await repository.getByTransferId(op.transferId!)).length;
            if (legs == 1) break;
            deleted.add(op.id);
            await deleteTransaction(repository: repository, id: op.id);
          case 5:
            final n = next++;
            await phone.addCategory('$name-c$n', 'Catégorie $n', icon: 'k$n');
          case 6:
            if (expenses.isEmpty) break;
            final c = expenses[random.nextInt(expenses.length)];
            await updateCategory(
              phone.ref,
              id: c.id,
              type: c.type,
              name: 'Renommée ${next++}',
              iconId: c.iconId,
              colorRef: const ColorRef.palette(2),
            );
          case 7:
            if (expenses.length < 2) break;
            await archiveCategory(
              phone.ref,
              expenses[random.nextInt(expenses.length)].id,
            );
          case 8:
            final transfer = random.nextBool();
            final n = next++;
            await phone.upsertPayment(
              ScheduledPayment(
                id: '$name-s$n',
                accountId: transfer ? perso : joint,
                toAccountId: transfer ? joint : null,
                amount: Money(-(300 + n)),
                categoryId: transfer ? null : anyCategory(),
                label: 'Programmé $n',
                kind: transfer
                    ? ScheduledPaymentKind.transfer
                    : ScheduledPaymentKind.bill,
                recurrence: Recurrence(
                  start: DateTime(day.year, day.month, day.day + 1),
                  interval: const Interval(1, IntervalUnit.week),
                  end: const RecurrenceEnd.never(),
                ),
                materializedThrough: day,
              ),
            );
          case 9:
            if (payments.isEmpty) break;
            final s = payments[random.nextInt(payments.length)];
            await setScheduledPaymentActive(phone.ref, s.id, !s.active);
          case 10:
            if (payments.isEmpty || random.nextBool()) break;
            await phone.container
                .read(scheduledPaymentRepositoryProvider)
                .delete(payments[random.nextInt(payments.length)].id);
          case 11 || 12:
            final before = {for (final o in ops) o.id};
            await phone.container.read(_materialize)(day);
            added.addAll([
              for (final o in await phone.ops())
                if (!before.contains(o.id)) o.id,
            ]);
        }
      }
    }

    final initiator = random.nextBool() ? t.a : t.b;
    if (random.nextInt(3) == 0) {
      final open = (await initiator.state()).disagreements;
      if (open.isNotEmpty) {
        await initiator.sharing.settle(
          open[random.nextInt(open.length)].id,
          keepMine: random.nextBool(),
        );
      }
    }
    if (random.nextBool()) {
      t.net.cut(Cut.values[random.nextInt(2)]);
    }
    final privates = [
      await _private(t.a, 'a-perso'),
      await _private(t.b, 'b-perso'),
    ];
    await initiator.sync();
    t.net.heal();
    final why = 'seed $seed, round $round';
    expect(await _private(t.a, 'a-perso'), privates[0], reason: why);
    expect(await _private(t.b, 'b-perso'), privates[1], reason: why);
  }

  final why = 'seed $seed';
  final privates = [
    await _private(t.a, 'a-perso'),
    await _private(t.b, 'b-perso'),
  ];
  expect(await t.a.sync(), SyncOutcome.done, reason: why);
  expect(await t.b.sync(), SyncOutcome.done, reason: why);
  expect(await _private(t.a, 'a-perso'), privates[0], reason: why);
  expect(await _private(t.b, 'b-perso'), privates[1], reason: why);

  final open = {
    for (final phone in [t.a, t.b])
      for (final d in (await phone.state()).disagreements) d.recordId,
  };
  expect(
    await _comparable(t.b, open),
    await _comparable(t.a, open),
    reason: why,
  );

  final ids = {for (final o in await t.a.ops()) o.id};
  expect(
    ids,
    containsAll(added.difference(deleted).difference(open)),
    reason: '$why: an operation nobody deleted was lost',
  );
  for (final e in fromBank.entries) {
    if (e.value.any((id) => deleted.contains(id) || open.contains(id))) {
      continue;
    }
    expect(
      e.value.intersection(ids),
      hasLength(1),
      reason: '$why: ${e.key} is not exactly one operation',
    );
  }

  Future<int> settled(Phone phone) async {
    var balance = await phone.balance(await phone.joint());
    for (final o in await phone.ops()) {
      if (open.contains(o.id)) balance -= o.amount.cents;
    }
    return balance;
  }

  expect(await settled(t.b), await settled(t.a), reason: why);
}
