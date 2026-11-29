import 'package:budget/application/app_log.dart';
import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/launch_sync.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_access_setup.dart';
import '../helpers/bank_connection_setup.dart';
import '../helpers/enable_banking_fixtures.dart';
import '../helpers/enable_banking_sync_setup.dart';
import '../helpers/fake_secret_store.dart';
import '../helpers/log_helpers.dart';
import '../helpers/pump_app.dart' show testNow;

/// Values of the recorded responses and of the entries that must never show
/// in the journal.
const _sensitive = [
  'acc-uid-1',
  'acc-uid-2',
  'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
  testApplicationId,
  'BOULANGERIE',
  'Boulangerie',
  'VIREMENT SALAIRE',
  'EMPLOYEUR',
  'key-page-2',
  '12.34',
  '12,34',
  '1500.00',
  '2500.50',
  'FR7600000000000000000000001',
];

void _expectClean(String text) {
  for (final value in _sensitive) {
    expect(text, isNot(contains(value)), reason: 'the journal leaks $value');
  }
}

Future<ProviderContainer> _syncSetUp({
  SyncBankServer? server,
  bool authAccepted = true,
}) async {
  final db = await syncDatabase(openingCents: 250050);
  addTearDown(db.close);
  final c = syncContainer(
    db: db,
    server: server ?? SyncBankServer(),
    store: connectedStore(),
    authAccepted: authAccepted,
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
  return c;
}

void main() {
  test(
    'a successful sync journals its start, its HTTP calls and its end',
    () async {
      final c = await _syncSetUp();

      await c.read(runSyncProvider)();

      final entries = (await journal(c)).reversed.toList();
      final sync = entries
          .where((e) => e.category == LogCategory.sync)
          .toList();
      expect(sync.first.level, LogLevel.info);
      expect(sync.first.message.toLowerCase(), contains('start'));
      expect(sync.last.level, LogLevel.info);
      expect(sync.last.message, matches(RegExp(r'imported\D*4\b')));
      expect(sync.last.message, matches(RegExp(r'matched\D*1\b')));
      expect(sync.last.message, matches(RegExp(r'\d+ ms')));

      final http = entries
          .where((e) => e.category == LogCategory.http)
          .toList();
      final transactions = http.where(
        (e) => e.message.contains('GET /accounts/{id}/transactions'),
      );
      expect(transactions, hasLength(3));
      expect(transactions.every((e) => e.message.contains('200')), isTrue);
      expect(
        // One linked account: three transaction pages, one balance call.
        http.where((e) => e.message.contains('GET /accounts/{id}/balances')),
        hasLength(1),
      );
      expect(http.every((e) => e.message.contains(RegExp(r'\d+ ms'))), isTrue);
      expect(entries.where((e) => e.level == LogLevel.error), isEmpty);
    },
  );

  test('the journal of a sync holds none of the sensitive values', () async {
    final c = await _syncSetUp();

    await c.read(runSyncProvider)();

    _expectClean(await journalText(c));
  });

  test('a 401 journals the HTTP status, the typed error and the failed '
      'sync', () async {
    final server = SyncBankServer()
      ..unauthorized.add('/accounts/acc-uid-1/transactions');
    final c = await _syncSetUp(server: server);

    await expectLater(
      c.read(runSyncProvider)(),
      throwsA(isA<BankAuthExpired>()),
    );

    final entries = await journal(c);
    expect(
      entries.where(
        (e) =>
            e.category == LogCategory.http &&
            e.message.contains('GET /accounts/{id}/transactions') &&
            e.message.contains('401'),
      ),
      isNotEmpty,
    );
    expect(
      entries.where(
        (e) =>
            e.category == LogCategory.bank &&
            e.level == LogLevel.error &&
            e.message.contains('BankAuthExpired'),
      ),
      isNotEmpty,
    );
    expect(
      entries.where(
        (e) =>
            e.category == LogCategory.sync &&
            e.level == LogLevel.error &&
            e.message.contains('BankAuthExpired'),
      ),
      isNotEmpty,
    );
    _expectClean(await journalText(c));
  });

  test('a typed Enable Banking error journals its error code', () async {
    final server = SyncBankServer()
      ..failures['/accounts/acc-uid-1/transactions'] = (
        status: 400,
        body: enableBankingFixture('error_expired_session'),
      );
    final c = await _syncSetUp(server: server);

    await expectLater(c.read(runSyncProvider)(), throwsA(isA<BudgetError>()));

    final text = await journalText(c);
    expect(text, contains('EXPIRED_SESSION'));
    expect(text, contains('400'));
    expect(text, isNot(contains('Session has expired')));
  });

  test(
    'a launch sync skipped because the last one is recent says why',
    () async {
      final c = await _syncSetUp();
      await c
          .read(bankSyncRepositoryProvider)
          .setLastSync(testNow.subtract(const Duration(hours: 23)));

      await c.read(launchSyncProvider.future);

      final launch = (await journal(c)).where(
        (e) => e.category == LogCategory.sync && e.message.contains('launch'),
      );
      expect(launch, hasLength(1));
      expect(launch.single.message.toLowerCase(), contains('skipped'));
      expect(launch.single.message.toLowerCase(), contains('recent'));
    },
  );

  test('a launch sync that runs is journaled as done', () async {
    final c = await _syncSetUp();

    await c.read(launchSyncProvider.future);

    final launch = (await journal(c)).where(
      (e) => e.category == LogCategory.sync && e.message.contains('launch'),
    );
    expect(launch, hasLength(1));
    expect(launch.single.message.toLowerCase(), isNot(contains('skipped')));
  });

  test('the app start is journaled', () async {
    final c = await _syncSetUp();

    await c.read(appLogProvider).logAppStart();

    final starts = (await journal(
      c,
    )).where((e) => e.category == LogCategory.app && e.level == LogLevel.info);
    expect(starts.single.message.toLowerCase(), contains('start'));
  });

  group('connecting a bank', () {
    Future<
      ({
        ProviderContainer container,
        FakeBankServer server,
        FakeAuthBrowser browser,
      })
    >
    connection({String? forgedState}) async {
      final db = AppDatabase(NativeDatabase.memory());
      await DemoData.seed(db);
      addTearDown(db.close);
      final server = FakeBankServer();
      final browser = FakeAuthBrowser(server, stateOverride: forgedState);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(
            FixedClock(DateTime.utc(2026, 11, 27, 10)),
          ),
          ...bankConnectionOverrides(
            server: server,
            browser: browser,
            store: FakeSecretStore({
              SecretKeys.applicationId: testApplicationId,
            }),
          ),
        ],
      );
      addTearDown(container.dispose);
      return (container: container, server: server, browser: browser);
    }

    test('the steps are journaled without the state or the code', () async {
      final s = await connection();
      final connect = s.container.read(bankConnectionProvider);
      final banks = await connect.listBanks();

      await connect.connect(banks.first);

      final entries = await journal(s.container);
      final bank = entries.where((e) => e.category == LogCategory.bank);
      expect(
        bank.where((e) => e.message.toLowerCase().contains('callback')),
        isNotEmpty,
      );
      expect(
        bank.where((e) => e.message.toLowerCase().contains('state')),
        isNotEmpty,
      );
      final http = entries
          .where((e) => e.category == LogCategory.http)
          .map((e) => e.message);
      expect(http.where((m) => m.contains('GET /aspsps')), hasLength(1));
      expect(http.where((m) => m.contains('POST /auth')), hasLength(1));
      expect(http.where((m) => m.contains('POST /sessions')), hasLength(1));
      final text = await journalText(s.container);
      for (final value in [
        s.server.sentState!,
        'code-123',
        'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
        testApplicationId,
        '11111111-2222-4333-8444-555555555555',
        'abc123',
      ]) {
        expect(text, isNot(contains(value)));
      }
    });

    test('a callback with another state is journaled as a mismatch', () async {
      final s = await connection(forgedState: 'forged-state-777');
      final connect = s.container.read(bankConnectionProvider);
      final banks = await connect.listBanks();

      await expectLater(
        connect.connect(banks.first),
        throwsA(isA<BankStateMismatch>()),
      );

      final entries = await journal(s.container);
      expect(
        entries.where(
          (e) =>
              e.category == LogCategory.bank &&
              e.level != LogLevel.info &&
              e.message.toLowerCase().contains('state'),
        ),
        isNotEmpty,
      );
      final text = await journalText(s.container);
      expect(text, isNot(contains('forged-state-777')));
      expect(text, isNot(contains(s.server.sentState!)));
      expect(text, isNot(contains('code-123')));
    });
  });
}
