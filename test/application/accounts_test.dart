import 'package:budget/application/accounts.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Gives the test a `Ref`, which the use cases take like the screens'.
final _refProvider = Provider<Ref>((ref) => ref);

void main() {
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

  Future<AccountRow> row(String id) =>
      (db.select(db.accounts)..where((a) => a.id.equals(id))).getSingle();

  test('addAccount writes Livret jeune with the current balance 500 € as '
      'opening balance 50 000 cents', () async {
    final created = await addAccount(
      container.read(_refProvider),
      name: 'Livret jeune',
      shortName: 'Jeune',
      kind: AccountKind.savings,
      number: '1234',
      colorRef: const ColorRef.palette(3),
      currentBalance: const Money(50000),
    );

    final r = await row(created.id);
    expect(r.name, 'Livret jeune');
    expect(r.shortName, 'Jeune');
    expect(r.kind, 'savings');
    expect(r.number, '1234');
    expect(r.colorIndex, 3);
    expect(r.colorArgb, isNull);
    expect(r.openingBalance, 50000);
    expect(created.openingBalance.cents, 50000);
    expect(await db.select(db.accounts).get(), hasLength(4));
  });

  test('a custom colour 0xFF112233 is stored as ColorRef.custom', () async {
    final created = await addAccount(
      container.read(_refProvider),
      name: 'Perso',
      shortName: 'Perso',
      kind: AccountKind.current,
      number: '0001',
      colorRef: const ColorRef.custom(0xFF112233),
      currentBalance: const Money(0),
    );

    final r = await row(created.id);
    expect(r.colorArgb, 0xFF112233);
    expect(r.colorIndex, isNull);
    expect(r.kind, 'current');
  });

  test('a created account shows up in accountsProvider with balance '
      '500 €, without manual invalidation', () async {
    container.listen(accountsProvider, (_, _) {});
    await container.read(accountsProvider.future);

    final created = await addAccount(
      container.read(_refProvider),
      name: 'Livret jeune',
      shortName: 'Jeune',
      kind: AccountKind.savings,
      number: '1234',
      colorRef: const ColorRef.palette(3),
      currentBalance: const Money(50000),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final accounts = container.read(accountsProvider).value!;
    expect(accounts.map((a) => a.id), contains(created.id));
    final balance = await container
        .read(accountRepositoryProvider)
        .watchBalance(created.id)
        .first;
    expect(balance.cents, 50000);
  });

  test(
    'updateAccount to a current balance of 1 000 € moves the opening '
    'balance by the same delta and leaves the transactions untouched',
    () async {
      const id = DemoData.currentAccountId;
      final transactionsBefore = await db.select(db.transactions).get();
      final openingBefore = (await row(id)).openingBalance;
      expect(openingBefore, 154229);
      final balanceBefore =
          (await container
                  .read(accountRepositoryProvider)
                  .watchBalance(id)
                  .first)
              .cents;

      await updateAccount(
        container.read(_refProvider),
        id: id,
        name: 'Compte courant',
        shortName: 'Courant',
        kind: AccountKind.current,
        number: '4821',
        colorRef: const ColorRef.palette(0),
        currentBalance: const Money(100000),
      );

      final balanceAfter =
          (await container
                  .read(accountRepositoryProvider)
                  .watchBalance(id)
                  .first)
              .cents;
      expect(balanceAfter, 100000);
      expect((await row(id)).openingBalance, 154229 + (100000 - balanceBefore));
      final transactionsAfter = await db.select(db.transactions).get();
      expect(
        transactionsAfter.map((t) => (t.id, t.amount, t.accountId)).toSet(),
        transactionsBefore.map((t) => (t.id, t.amount, t.accountId)).toSet(),
      );
      expect(transactionsAfter, hasLength(transactionsBefore.length));
    },
  );

  test(
    'updateAccount renames, retypes and recolours the account in place',
    () async {
      const id = DemoData.jointAccountId;

      await updateAccount(
        container.read(_refProvider),
        id: id,
        name: 'Compte famille',
        shortName: 'Famille',
        kind: AccountKind.savings,
        number: '9999',
        colorRef: const ColorRef.custom(0xFF00AA55),
        currentBalance: const Money(0),
      );

      final r = await row(id);
      expect(r.name, 'Compte famille');
      expect(r.shortName, 'Famille');
      expect(r.kind, 'savings');
      expect(r.number, '9999');
      expect(r.colorArgb, 0xFF00AA55);
      expect(await db.select(db.accounts).get(), hasLength(3));
    },
  );
}
