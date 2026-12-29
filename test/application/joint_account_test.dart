import 'package:budget/application/accounts.dart';
import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  const current = DemoData.currentAccountId;
  const joint = DemoData.jointAccountId;

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await demoDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Account> account(String id) async =>
      (await container.read(accountRepositoryProvider).getById(id))!;

  Future<void> update(
    String id, {
    AccountKind? kind,
    String? myName,
    String? otherName,
  }) async {
    final balance = await container
        .read(accountRepositoryProvider)
        .watchBalance(id)
        .first;
    await updateAccount(
      container.read(useCaseRefProvider),
      id: id,
      kind: kind,
      myName: myName,
      otherName: otherName,
      currentBalance: balance,
    );
  }

  String me(Account a) => a.people.firstWhere((p) => p.id == a.myPersonId).name;

  String other(Account a) =>
      a.people.firstWhere((p) => p.id != a.myPersonId).name;

  String otherId(Account a) =>
      a.people.firstWhere((p) => p.id != a.myPersonId).id;

  Future<List<Transaction>> labelled(String label) async {
    final all = await container
        .read(transactionRepositoryProvider)
        .watchAll()
        .first;
    return all.where((t) => t.label == label).toList();
  }

  Future<List<ScheduledPayment>> payments() =>
      container.read(scheduledPaymentRepositoryProvider).getAll();

  group('mode and names', () {
    test('turning the mode on gives the account two distinct persons, one of '
        'them « Moi »', () async {
      await update(current, kind: AccountKind.joint);

      final a = await account(current);
      expect(a.kind, AccountKind.joint);
      expect(a.people.map((p) => p.name), ['', '']);
      expect(a.people.map((p) => p.id).toSet(), hasLength(2));
      expect(a.people.map((p) => p.id), contains(a.myPersonId));
    });

    test('a new joint account has its two persons', () async {
      final created = await addAccount(
        container.read(useCaseRefProvider),
        name: 'Compte maison',
        shortName: 'Maison',
        kind: AccountKind.joint,
        number: '1111',
        colorRef: const ColorRef.palette(0),
        currentBalance: const Money(0),
        myName: 'Hugo',
        otherName: 'Léa',
      );

      final a = await account(created.id);
      expect(me(a), 'Hugo');
      expect(other(a), 'Léa');
    });

    test('the names are trimmed and renaming keeps the identifiers', () async {
      await update(
        joint,
        kind: AccountKind.joint,
        myName: ' Hugo ',
        otherName: 'Léa',
      );
      final before = await account(joint);
      expect(me(before), 'Hugo');
      expect(other(before), 'Léa');

      await update(joint, otherName: 'Zoé');

      final after = await account(joint);
      expect(me(after), 'Hugo');
      expect(other(after), 'Zoé');
      expect(after.myPersonId, before.myPersonId);
      expect(otherId(after), otherId(before));
    });

    test('turning the mode off, to savings, then on again keeps the persons '
        'and the person of the operations', () async {
      await update(joint, myName: 'Hugo', otherName: 'Léa');
      final before = await account(joint);
      await addTransaction(
        repository: container.read(transactionRepositoryProvider),
        clock: container.read(clockProvider),
        accountId: joint,
        amount: const Money(-1250),
        label: 'Marché',
        personId: otherId(before),
      );

      await update(joint, kind: AccountKind.savings);
      expect((await account(joint)).kind, AccountKind.savings);
      await update(joint, kind: AccountKind.joint);

      final after = await account(joint);
      expect(after.people.map((p) => (p.id, p.name)).toSet(), {
        (before.myPersonId, 'Hugo'),
        (otherId(before), 'Léa'),
      });
      expect(after.myPersonId, before.myPersonId);
      expect((await labelled('Marché')).single.personId, otherId(before));
    });

    test('changing the monthly budget keeps the persons', () async {
      await update(joint, myName: 'Hugo', otherName: 'Léa');

      await setAccountMonthlyBudget(
        container.read(useCaseRefProvider),
        joint,
        const Money(50000),
      );

      final a = await account(joint);
      expect(me(a), 'Hugo');
      expect(other(a), 'Léa');
    });
  });

  group('person of an operation', () {
    test('a transfer records the person on both movements, and changing it '
        'changes both', () async {
      await addTransfer(
        repository: container.read(transactionRepositoryProvider),
        clock: container.read(clockProvider),
        fromAccountId: current,
        toAccountId: joint,
        amount: const Money(30000),
        label: 'Virement test',
        personId: 'person-lea',
      );
      final legs = await labelled('Virement test');
      expect(legs.map((t) => t.personId), ['person-lea', 'person-lea']);

      final leg = legs.first;
      await updateTransaction(
        repository: container.read(transactionRepositoryProvider),
        transaction: Transaction(
          id: leg.id,
          accountId: leg.accountId,
          date: leg.date,
          amount: leg.amount,
          label: leg.label,
          source: leg.source,
          transferId: leg.transferId,
          personId: 'person-hugo',
        ),
      );

      expect((await labelled('Virement test')).map((t) => t.personId), [
        'person-hugo',
        'person-hugo',
      ]);
    });

    test('a future entry and a repetition keep the person', () async {
      final repository = container.read(scheduledPaymentRepositoryProvider);
      await scheduleEntry(
        repository: repository,
        date: DateTime(2026, 12, 20),
        accountId: joint,
        amount: const Money(-4000),
        label: 'Cadeau',
        personId: 'person-lea',
      );
      await scheduleRepeat(
        repository: repository,
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 11, 27),
        ),
        accountId: joint,
        amount: const Money(-1500),
        label: 'Ménage',
        personId: 'person-lea',
      );

      final all = await payments();
      expect(all.firstWhere((p) => p.label == 'Cadeau').personId, 'person-lea');
      expect(all.firstWhere((p) => p.label == 'Ménage').personId, 'person-lea');
    });

    test('a due occurrence takes the person of its payment, both movements '
        'of a transfer included', () async {
      final repository = container.read(scheduledPaymentRepositoryProvider);
      await scheduleEntry(
        repository: repository,
        date: DateTime(2026, 11, 28),
        accountId: joint,
        amount: const Money(-4000),
        label: 'Cadeau',
        personId: 'person-lea',
      );
      await scheduleEntry(
        repository: repository,
        date: DateTime(2026, 11, 28),
        accountId: current,
        toAccountId: joint,
        amount: const Money(-20000),
        label: 'Cagnotte',
        personId: 'person-hugo',
      );

      await materializeDueOccurrences(
        container.read(useCaseRefProvider),
        DateTime(2026, 11, 28),
      );

      expect((await labelled('Cadeau')).single.personId, 'person-lea');
      expect((await labelled('Cagnotte')).map((t) => t.personId), [
        'person-hugo',
        'person-hugo',
      ]);
    });

    test('pausing and resuming a payment keeps its person', () async {
      await scheduleEntry(
        repository: container.read(scheduledPaymentRepositoryProvider),
        date: DateTime(2026, 12, 20),
        accountId: joint,
        amount: const Money(-4000),
        label: 'Cadeau',
        personId: 'person-lea',
      );
      final id = (await payments()).firstWhere((p) => p.label == 'Cadeau').id;

      final ref = container.read(useCaseRefProvider);
      await setScheduledPaymentActive(ref, id, false);
      await setScheduledPaymentActive(ref, id, true);

      final payment = (await payments()).firstWhere((p) => p.id == id);
      expect(payment.personId, 'person-lea');
    });
  });
}
