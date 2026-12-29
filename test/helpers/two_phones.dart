import 'dart:convert';

import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/providers.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'fake_phone_link.dart';
import 'fake_secret_store.dart';

export 'fake_phone_link.dart';

const hugoId = 'p-hugo';
const leaId = 'p-lea';

class MutableClock implements Clock {
  DateTime value = DateTime(2026, 11, 27, 10);

  @override
  DateTime now() => value;
}

/// One phone: its database, its container and its end of the network.
class Phone {
  Phone(this.link, {List<Override> overrides = const []})
    : db = AppDatabase(NativeDatabase.memory()) {
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        secretStoreProvider.overrideWithValue(FakeSecretStore()),
        phoneLinkProvider.overrideWithValue(link),
        ...overrides,
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  }

  final FakePhoneLink link;
  final AppDatabase db;
  final clock = MutableClock();
  late final ProviderContainer container;

  Sharing get sharing => container.read(sharingProvider);
  Ref get ref => container.read(useCaseRefProvider);

  Future<SharingState> state() => sharing.watchState().first;

  /// Id of the shared account on this phone.
  Future<String> joint() async => (await state()).accountId!;

  Future<SyncOutcome> sync() => sharing.synchronize();

  Future<void> addAccount({
    required String id,
    required String name,
    String? shortName,
    AccountKind kind = AccountKind.current,
    int opening = 0,
    int? budget,
    String number = '0000',
    String? bankUid,
    int color = 0,
    List<Person> people = const [],
    String? me,
  }) => container
      .read(accountRepositoryProvider)
      .add(
        Account(
          id: id,
          name: name,
          shortName: shortName ?? name,
          number: number,
          kind: kind,
          colorRef: ColorRef.palette(color),
          openingBalance: Money(opening),
          monthlyBudget: budget == null ? null : Money(budget),
          bankAccountUid: bankUid,
          people: people,
          myPersonId: me,
        ),
      );

  Future<void> addCategory(
    String id,
    String name, {
    CategoryType type = CategoryType.expense,
    String icon = 'cart',
    ColorRef color = const ColorRef.palette(0),
    int? budget,
  }) => container
      .read(categoryRepositoryProvider)
      .upsert(
        Category(
          id: id,
          type: type,
          name: name,
          iconId: icon,
          colorRef: color,
          monthlyBudget: budget == null ? null : Money(budget),
          archived: false,
        ),
      );

  Future<List<Category>> categories() =>
      container.read(categoryRepositoryProvider).watchAll().first;

  Future<Account> account(String id) async =>
      (await container.read(accountRepositoryProvider).getById(id))!;

  Future<int> balance(String id) async =>
      (await container.read(accountRepositoryProvider).watchBalance(id).first)
          .cents;

  /// Adds an operation; on the shared account when [account] is not given.
  Future<void> add(
    String id,
    int cents, {
    String? account,
    int day = 20,
    String label = 'op',
    String? category,
    String? person,
    String? reference,
    TransactionSource source = TransactionSource.manual,
  }) async => container
      .read(transactionRepositoryProvider)
      .add(
        Transaction(
          id: id,
          accountId: account ?? await joint(),
          date: DateTime(2026, 11, day),
          amount: Money(cents),
          categoryId: category,
          label: label,
          source: source,
          bankReference: reference,
          personId: person,
        ),
      );

  Future<Transaction?> op(String id) =>
      container.read(transactionRepositoryProvider).getById(id);

  /// Operations of [account] (default: the shared one).
  Future<List<Transaction>> ops([String? account]) async => container
      .read(transactionRepositoryProvider)
      .watchAll(accountId: account ?? await joint())
      .first;

  Future<List<Transaction>> allOps() =>
      container.read(transactionRepositoryProvider).watchAll().first;

  /// Writes the operation [id] again with some fields changed, without any
  /// of the guards of the use cases.
  Future<void> edit(
    String id, {
    int? cents,
    int? day,
    String? label,
    String? category,
    String? person,
  }) async {
    final t = (await op(id))!;
    await container
        .read(transactionRepositoryProvider)
        .update(
          Transaction(
            id: t.id,
            accountId: t.accountId,
            date: day == null ? t.date : DateTime(2026, 11, day),
            amount: cents == null ? t.amount : Money(cents),
            categoryId: category ?? t.categoryId,
            label: label ?? t.label,
            source: t.source,
            transferId: t.transferId,
            scheduledPaymentId: t.scheduledPaymentId,
            bankReference: t.bankReference,
            personId: person ?? t.personId,
          ),
        );
  }

  Future<void> remove(String id) =>
      container.read(transactionRepositoryProvider).delete(id);

  Future<List<ScheduledPayment>> payments() =>
      container.read(scheduledPaymentRepositoryProvider).getAll();

  Future<void> upsertPayment(ScheduledPayment p) =>
      container.read(scheduledPaymentRepositoryProvider).upsert(p);

  /// What both phones must agree on, one line per record of the shared
  /// account, independent of local identifiers.
  Future<Map<String, String>> shared() async {
    final id = await joint();
    final a = await account(id);
    final names = {
      for (final c in await categories()) c.id: c.name.toLowerCase(),
    };
    String day(DateTime? d) => d?.toIso8601String().substring(0, 10) ?? '-';
    final people = [for (final p in a.people) '${p.id}=${p.name}']..sort();
    return {
      'account':
          '${a.name}|${a.openingBalance.cents}|${a.monthlyBudget?.cents}|'
          '$people',
      for (final t in await ops())
        t.id:
            '${day(t.date)}|${t.amount.cents}|${t.label}|'
            '${names[t.categoryId]}|${t.personId}|${t.scheduledPaymentId}',
      for (final p in await payments())
        if (p.accountId == id || p.toAccountId == id)
          'payment:${p.id}':
              '${p.amount.cents}|${p.label}|${names[p.categoryId]}|'
              '${p.personId}|${p.active}|${day(p.materializedThrough)}|'
              '${day(p.shift?.from)}>${day(p.shift?.to)}',
    };
  }

  /// Every table of user data, to check that nothing was written.
  Future<String> dump() async {
    final out = <Object?>[];
    for (final table in [
      'accounts',
      'categories',
      'transactions',
      'scheduled_payments',
      'bank_transactions',
    ]) {
      final rows = await db.customSelect('SELECT * FROM $table').get();
      out.add([for (final r in rows) r.data.toString()]..sort());
    }
    return jsonEncode(out);
  }
}

/// Two phones on a fake network. Hugo (A) shows the QR code, Léa (B) scans.
class TwoPhones {
  TwoPhones._(this.net, this.a, this.b);

  final FakeNetwork net;
  final Phone a;
  final Phone b;

  /// A has its joint account `a-joint` (opening 1 000,00 EUR, budget
  /// 2 000,00) and the category `a-cat-food` « Courses » ; B has `b-joint`
  /// with its own persons and the category `b-cat-food` « courses ».
  static Future<TwoPhones> create({
    List<Override> aOverrides = const [],
    List<Override> bOverrides = const [],
  }) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final net = FakeNetwork();
    final a = Phone(net.a, overrides: aOverrides);
    final b = Phone(net.b, overrides: bOverrides);
    await a.addAccount(
      id: 'a-joint',
      name: 'Maison commune',
      shortName: 'Maison',
      kind: AccountKind.joint,
      opening: 100000,
      budget: 200000,
      color: 1,
      people: const [
        Person(id: hugoId, name: 'Hugo'),
        Person(id: leaId, name: 'Léa'),
      ],
      me: hugoId,
    );
    await a.addCategory('a-cat-food', 'Courses');
    await b.addAccount(
      id: 'b-joint',
      name: 'Joint de Léa',
      kind: AccountKind.joint,
      opening: 5000,
      color: 4,
      people: const [
        Person(id: 'b-me', name: 'Moi-même'),
        Person(id: 'b-other', name: 'Lui'),
      ],
      me: 'b-me',
    );
    await b.addCategory('b-cat-food', 'courses');
    return TwoPhones._(net, a, b);
  }

  /// QR code, scan and the confirmation of both codes.
  Future<void> associate() async {
    await a.sharing.offer('a-joint');
    final incoming = a.sharing.pairingRequests.first;
    final mine = await b.sharing.join(net.a.invitation!);
    final theirs = await incoming;
    final confirmed = await Future.wait([
      a.sharing.confirm(theirs),
      b.sharing.confirm(mine),
    ]);
    expect(confirmed, [true, true]);
  }

  /// Associates, then B merges into [into] (null: a new account).
  Future<UnionSummary> pair({String? into = 'b-joint'}) async {
    await associate();
    return b.sharing.unite(accountId: into);
  }

  /// Both phones hold the same shared account, nothing left to decide.
  Future<void> expectSame() async {
    expect(await b.shared(), await a.shared());
    expect((await a.state()).disagreements, isEmpty);
    expect((await b.state()).disagreements, isEmpty);
  }
}
