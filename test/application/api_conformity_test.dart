import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_access_setup.dart';
import '../helpers/bank_connection_setup.dart';
import '../helpers/enable_banking_fixtures.dart';
import '../helpers/enable_banking_sync_setup.dart';
import '../helpers/fake_secret_store.dart';

Future<List<ReconciliationItem>> _openItems(ProviderContainer c) async {
  final sub = c.listen(openItemsProvider, (_, _) {});
  addTearDown(sub.close);
  return c.read(openItemsProvider.future);
}

void main() {
  test('connecting to a bank capped at 90 days asks for 90 days', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await DemoData.seed(db);
    addTearDown(db.close);
    final server = FakeBankServer();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
        ...bankConnectionOverrides(
          server: server,
          browser: FakeAuthBrowser(server),
          store: FakeSecretStore({SecretKeys.applicationId: testApplicationId}),
        ),
      ],
    );
    addTearDown(container.dispose);
    final connection = container.read(bankConnectionProvider);

    final banks = await connection.listBanks();
    await connection.connect(
      banks.singleWhere((b) => b.name == 'Credit Fictif'),
    );

    final auth = server.authBodies.single;
    expect((auth['access'] as Map)['valid_until'], '2027-02-25T10:00:00Z');
  });

  test('two syncs of a transaction without reference import it once', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(
        transactionsJson: enableBankingFixture('transactions_no_reference'),
      ),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    final first = await c.read(runSyncProvider)();
    final second = await c.read(runSyncProvider)();

    expect(first.imported, 1);
    expect(second.imported, 0);
  });

  test('a transaction without date does not fail the sync', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(
        transactionsJson: enableBankingFixture('transactions_no_date'),
      ),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    final result = await c.read(runSyncProvider)();

    expect(result.imported, 1);
  });

  test('only booked transactions are imported by the sync', () async {
    final db = await syncDatabase(openingCents: 250050);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(
        transactionsJson: enableBankingFixture('transactions_mixed_status'),
      ),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    final result = await c.read(runSyncProvider)();

    expect(result.imported, 1);
  });

  test('a CLAV balance alone is used for the balance gap', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(
        balancesJson: enableBankingFixture('balances_clav'),
      ),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    await c.read(runSyncProvider)();

    final gaps = (await _openItems(c)).whereType<BalanceGapItem>().toList();
    expect(gaps.single.bankBalance.cents, 250050);
  });

  test('an INFO balance alone gives no balance gap', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final c = syncContainer(
      db: db,
      server: SyncBankServer(
        balancesJson: enableBankingFixture('balances_info'),
      ),
      store: connectedStore(),
    );
    addTearDown(c.dispose);

    await c.read(runSyncProvider)();

    expect((await _openItems(c)).whereType<BalanceGapItem>(), isEmpty);
  });

  test('a 400 EXPIRED_SESSION during the sync is an expired access', () async {
    final db = await syncDatabase(openingCents: 240000);
    addTearDown(db.close);
    final server = SyncBankServer()
      ..failures['/accounts/acc-uid-1/transactions'] = (
        status: 400,
        body: enableBankingFixture('error_expired_session'),
      );
    final c = syncContainer(db: db, server: server, store: connectedStore());
    addTearDown(c.dispose);
    final expired = c.listen(bankAccessExpiredProvider, (_, _) {});
    addTearDown(expired.close);
    expect(await c.read(bankAccessExpiredProvider.future), isFalse);

    await expectLater(
      c.read(runSyncProvider)(),
      throwsA(isA<BankAuthExpired>()),
    );

    expect(await c.read(bankAccessExpiredProvider.future), isTrue);
  });

  group('renew', () {
    Future<(FakeBankServer, BankConnection)> renewSetup(
      Map<String, String> secrets,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      await DemoData.seed(db);
      addTearDown(db.close);
      final server = FakeBankServer();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(
            FixedClock(DateTime.utc(2026, 11, 27, 10)),
          ),
          ...bankConnectionOverrides(
            server: server,
            browser: FakeAuthBrowser(server),
            store: FakeSecretStore({
              SecretKeys.applicationId: testApplicationId,
              SecretKeys.bankName: 'Credit Fictif',
              SecretKeys.bankCountry: 'FR',
              ...secrets,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      return (server, container.read(bankConnectionProvider));
    }

    test('uses the remembered maximum validity (90 days)', () async {
      final (server, connection) = await renewSetup({
        SecretKeys.bankMaxConsentSeconds: '7776000',
      });

      await connection.renew();

      final auth = server.authBodies.single;
      expect((auth['access'] as Map)['valid_until'], '2027-02-25T10:00:00Z');
    });

    test('without the remembered value, reads it again from /aspsps', () async {
      final (server, connection) = await renewSetup({});

      await connection.renew();

      expect(server.routes, contains('GET /aspsps'));
      final auth = server.authBodies.single;
      expect((auth['access'] as Map)['valid_until'], '2027-02-25T10:00:00Z');
    });
  });
}
