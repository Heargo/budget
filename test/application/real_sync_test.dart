import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/enable_banking_source.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/enable_banking_sync_setup.dart';
import '../helpers/fake_secret_store.dart';

Future<List<ReconciliationItem>> _openItems(ProviderContainer c) async {
  final sub = c.listen(openItemsProvider, (_, _) {});
  addTearDown(sub.close);
  return c.read(openItemsProvider.future);
}

Future<int> _entryCount(ProviderContainer c) async =>
    (await c.read(transactionRepositoryProvider).watchAll().first).length;

void main() {
  test('bankSourceProvider is the Enable Banking source by default', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    expect(c.read(bankSourceProvider), isA<EnableBankingSource>());
  });

  test('without bank access configured, runSync fails and writes '
      'nothing', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final server = SyncBankServer();
    final c = syncContainer(db: db, server: server, store: FakeSecretStore());
    addTearDown(c.dispose);

    await expectLater(
      c.read(runSyncProvider)(),
      throwsA(isA<BankNotConfigured>()),
    );

    expect(server.sent, isEmpty);
    expect(await c.read(bankSyncRepositoryProvider).lastSync(), isNull);
  });

  test('runSync imports, deduplicates and reconciles the recorded '
      'responses', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(),
      store: connectedStore(),
    );
    addTearDown(c.dispose);
    await c
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: 'man-bakery',
            accountId: syncAccountId,
            date: DateTime(2026, 11, 25),
            amount: const Money(-1234),
            categoryId: 'cat-groceries',
            label: 'Boulangerie',
            source: TransactionSource.manual,
          ),
        );

    final first = await c.read(runSyncProvider)();
    final second = await c.read(runSyncProvider)();

    expect(first.imported, 4);
    expect(second.imported, 0);
    final bakery = await c
        .read(transactionRepositoryProvider)
        .getById('man-bakery');
    expect(bakery!.source, TransactionSource.matched);
    expect(bakery.bankReference, 'ref-1');
    expect(
      (await _openItems(c)).whereType<BalanceGapItem>().length,
      (await _openItems(c)).length,
    );
    final stored = await c
        .read(bankSyncRepositoryProvider)
        .known(syncAccountId);
    expect(stored.map((b) => b.reference).toList()..sort(), [
      'ref-1',
      'ref-2',
      'ref-3',
      'ref-4',
    ]);
    final entries = await c
        .read(transactionRepositoryProvider)
        .watchAll()
        .first;
    expect(
      entries.where(
        (t) => {'ref-2', 'ref-3', 'ref-4'}.contains(t.bankReference),
      ),
      isEmpty,
    );
  });

  test('a gap with the bank balance opens an Écart de solde item, the '
      'balance is not corrected', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(),
      store: connectedStore(),
    );
    addTearDown(c.dispose);
    final entries = await _entryCount(c);

    await c.read(runSyncProvider)();

    final gaps = (await _openItems(c)).whereType<BalanceGapItem>().toList();
    expect(gaps, hasLength(1));
    expect(gaps.single.accountId, syncAccountId);
    expect(gaps.single.bankBalance, const Money(250050));
    expect(gaps.single.appBalance, const Money(240000));
    expect(
      await c.read(accountRepositoryProvider).watchBalance(syncAccountId).first,
      const Money(240000),
    );
    expect(await _entryCount(c), entries);
  });

  test('no gap item when the balances agree', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    await c.read(runSyncProvider)();

    expect((await _openItems(c)).whereType<BalanceGapItem>(), isEmpty);
  });

  test('AuthDenied on signing stops the sync, nothing written', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final server = SyncBankServer();
    final c = syncContainer(
      db: db,
      server: server,
      store: connectedStore(),
      authAccepted: false,
    );
    addTearDown(c.dispose);
    final entries = await _entryCount(c);

    await expectLater(c.read(runSyncProvider)(), throwsA(isA<AuthDenied>()));

    expect(server.sent, isEmpty);
    expect(await c.read(bankSyncRepositoryProvider).pending(), isEmpty);
    expect(await c.read(bankSyncRepositoryProvider).lastSync(), isNull);
    expect(await _openItems(c), isEmpty);
    expect(await _entryCount(c), entries);
  });

  test('a 401 midway: access expired, nothing partial is kept', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final server = SyncBankServer()
      ..unauthorized.add('/accounts/acc-uid-2/transactions');
    final c = syncContainer(
      db: db,
      server: server,
      store: connectedStore(
        links: {'acc-uid-1': syncAccountId, 'acc-uid-2': 'acc-savings'},
      ),
    );
    addTearDown(c.dispose);
    final expired = c.listen(bankAccessExpiredProvider, (_, _) {});
    addTearDown(expired.close);
    expect(await c.read(bankAccessExpiredProvider.future), isFalse);
    final entries = await _entryCount(c);

    await expectLater(
      c.read(runSyncProvider)(),
      throwsA(isA<BankAuthExpired>()),
    );

    // The first account was fetched, yet none of it was kept.
    expect(server.paths, contains('/accounts/acc-uid-1/transactions'));
    expect(await c.read(bankSyncRepositoryProvider).pending(), isEmpty);
    expect(await c.read(bankSyncRepositoryProvider).lastSync(), isNull);
    expect(await _openItems(c), isEmpty);
    expect(await _entryCount(c), entries);
    expect(await c.read(bankAccessExpiredProvider.future), isTrue);
  });

  test('access is expired once valid_until has passed, by the clock', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(),
      store: connectedStore(validUntil: '2026-11-20T10:00:00Z'),
    );
    addTearDown(c.dispose);
    final sub = c.listen(bankAccessExpiredProvider, (_, _) {});
    addTearDown(sub.close);

    expect(await c.read(bankAccessExpiredProvider.future), isTrue);
  });
}
