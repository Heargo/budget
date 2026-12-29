import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/auth_browser.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_access_setup.dart';
import '../helpers/bank_connection_setup.dart';
import '../helpers/fake_secret_store.dart';

Future<
  ({
    ProviderContainer container,
    FakeBankServer server,
    FakeAuthBrowser browser,
    FakeSecretStore store,
  })
>
_setup({String? forgedState}) async {
  final db = AppDatabase(NativeDatabase.memory());
  await DemoData.seed(db);
  addTearDown(db.close);
  final server = FakeBankServer();
  final browser = FakeAuthBrowser(server, stateOverride: forgedState);
  final store = FakeSecretStore({SecretKeys.applicationId: testApplicationId});
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(
        FixedClock(DateTime.utc(2026, 11, 27, 10)),
      ),
      ...bankConnectionOverrides(
        server: server,
        browser: browser,
        store: store,
      ),
    ],
  );
  addTearDown(container.dispose);
  return (container: container, server: server, browser: browser, store: store);
}

void main() {
  test('list banks, consent, session, then link two bank accounts', () async {
    final s = await _setup();
    final connection = s.container.read(bankConnectionProvider);

    final banks = await connection.listBanks();
    expect(banks.map((b) => b.name), ['Banque Exemple', 'Credit Fictif']);

    final session = await connection.connect(banks.first);
    expect(session.sessionId, 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
    expect(session.accounts.map((a) => a.uid), ['acc-uid-1', 'acc-uid-2']);

    await connection.linkAccounts({
      'acc-uid-1': DemoData.currentAccountId,
      'acc-uid-2': DemoData.jointAccountId,
    });

    expect(s.server.routes, ['GET /aspsps', 'POST /auth', 'POST /sessions']);
    final auth = s.server.authBodies.single;
    expect((auth['aspsp'] as Map)['name'], 'Banque Exemple');
    expect((auth['aspsp'] as Map)['country'], 'FR');
    // Now + 180 days.
    expect((auth['access'] as Map)['valid_until'], '2027-05-26T10:00:00Z');
    expect(auth['state'], isNotEmpty);
    expect(
      auth['redirect_url'],
      'https://heargo.github.io/budget/bank-callback/',
    );
    expect(s.browser.opened, [
      Uri.parse('https://bank.example.test/consent?id=abc123'),
    ]);
    expect(s.server.posts('/sessions').single.body, contains('code-123'));

    expect(s.store.values[SecretKeys.sessionId], session.sessionId);
    expect(
      s.store.values.values.where((v) => v.contains('acc-uid-1')),
      isNotEmpty,
    );
    // The bank may grant less than asked: the session's date is kept.
    expect(await connection.validUntil(), DateTime.utc(2027, 5, 20, 10));
    expect(await connection.linkedAccounts(), {
      'acc-uid-1': 'acc-current',
      'acc-uid-2': 'acc-joint',
    });
  });

  // docs/bank-callback/ picks the app to open from this prefix.
  test('the state sent starts with the application id, and the app listens on '
      'its scheme', () async {
    final s = await _setup();
    final connection = s.container.read(bankConnectionProvider);
    final banks = await connection.listBanks();

    final session = await connection.connect(banks.first);

    expect(bankCallbackLink, 'fr.heargo.budget://bank-callback');
    expect(
      s.server.sentState,
      matches(
        RegExp(
          r'^fr\.heargo\.budget\.[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-'
          r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ),
      ),
    );
    expect(session.sessionId, 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
  });

  test('a different state on return is refused, no session created', () async {
    final s = await _setup(forgedState: 'forged-state');
    final connection = s.container.read(bankConnectionProvider);
    final banks = await connection.listBanks();

    await expectLater(
      connection.connect(banks.first),
      throwsA(isA<BankStateMismatch>()),
    );

    expect(s.server.posts('/sessions'), isEmpty);
    expect(s.store.values.containsKey(SecretKeys.sessionId), isFalse);
    expect(await connection.validUntil(), isNull);
  });
}
