import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/bank_connection_setup.dart';
import '../../../helpers/fake_secret_store.dart';
import '../../../helpers/pump_app.dart';

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BudgetApp)));

FakeSecretStore _configuredStore([Map<String, String> extra = const {}]) =>
    FakeSecretStore({SecretKeys.applicationId: testApplicationId, ...extra});

/// Settings → Ajouter une banque → Banque Exemple, up to the link screen.
Future<void> _addBank(WidgetTester tester) async {
  await _openSettings(tester);
  await _tap(tester, const Key('settings.bank.add'));
  await tester.tap(find.text('Banque Exemple'));
  await tester.pumpAndSettle();
}

/// The end of the consent [delay] after the test clock, as the bank stores it
/// (UTC). Built from [testNow], which is local time, so that the 7-day window
/// holds in every time zone.
String _validUntilIn(Duration delay) =>
    testNow.toUtc().add(delay).toIso8601String();

void main() {
  testWidgets('add a bank: search, consent, link two accounts', (tester) async {
    final server = FakeBankServer();
    final browser = FakeAuthBrowser(server);
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: browser,
        store: _configuredStore(),
      ),
    );
    await _openSettings(tester);
    await _tap(tester, const Key('settings.bank.add'));
    expect(find.text('Banque Exemple'), findsOneWidget);
    expect(find.text('Credit Fictif'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('bank.search')), 'cred');
    await tester.pumpAndSettle();
    expect(find.text('Banque Exemple'), findsNothing);
    expect(find.text('Credit Fictif'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('bank.search')), 'banque');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Banque Exemple'));
    await tester.pumpAndSettle();
    expect(browser.opened, hasLength(1));

    await _tap(tester, const Key('bank.link.acc-uid-1'));
    await _tap(tester, const Key('bank.link.acc-uid-1.acc-current'));
    await _tap(tester, const Key('bank.link.acc-uid-2'));
    await _tap(tester, const Key('bank.link.acc-uid-2.acc-joint'));
    await _tap(tester, const Key('bank.link.save'));

    expect(
      await _container(tester).read(bankConnectionProvider).linkedAccounts(),
      {'acc-uid-1': 'acc-current', 'acc-uid-2': 'acc-joint'},
    );
    expect(
      find.textContaining('Accès actif · renouveler avant le'),
      findsOneWidget,
    );
    expect(find.textContaining('2027'), findsWidgets);
  });

  testWidgets('a bank account can go to a new app account', (tester) async {
    final server = FakeBankServer();
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: FakeAuthBrowser(server),
        store: _configuredStore(),
      ),
    );
    await _addBank(tester);

    await _tap(tester, const Key('bank.link.acc-uid-1'));
    await _tap(tester, const Key('bank.link.acc-uid-1.new'));
    await tester.enterText(
      find.byKey(const Key('bank.newAccount.name')),
      'Compte pro',
    );
    await tester.pumpAndSettle();
    await _tap(tester, const Key('bank.newAccount.save'));
    await _tap(tester, const Key('bank.link.save'));

    final container = _container(tester);
    final accounts = (await tester.runAsync(
      () => container.read(accountRepositoryProvider).watchAll().first,
    ))!;
    final created = accounts.singleWhere((a) => a.name == 'Compte pro');
    final linked = (await tester.runAsync(
      () => container.read(bankConnectionProvider).linkedAccounts(),
    ))!;
    expect(linked, {'acc-uid-1': created.id});
  });

  testWidgets('a different state on return shows an error and no session', (
    tester,
  ) async {
    final server = FakeBankServer();
    final store = _configuredStore();
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: FakeAuthBrowser(server, stateOverride: 'forged'),
        store: store,
      ),
    );
    await _addBank(tester);

    expect(find.byKey(const Key('bank.connect.error')), findsOneWidget);
    expect(server.posts('/sessions'), isEmpty);
    expect(store.values.containsKey(SecretKeys.sessionId), isFalse);
    expect(find.textContaining('Accès actif'), findsNothing);
  });

  testWidgets('Renouveler l\'accès consents again on the same bank', (
    tester,
  ) async {
    final server = FakeBankServer();
    final browser = FakeAuthBrowser(server);
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: browser,
        store: _configuredStore(),
      ),
    );
    await _addBank(tester);
    await _tap(tester, const Key('bank.link.acc-uid-1'));
    await _tap(tester, const Key('bank.link.acc-uid-1.acc-current'));
    await _tap(tester, const Key('bank.link.save'));

    await _tap(tester, const Key('settings.bank.renew'));

    expect(browser.opened, hasLength(2));
    expect(server.authBodies, hasLength(2));
    expect((server.authBodies.last['aspsp'] as Map)['name'], 'Banque Exemple');
    expect(
      find.textContaining('Accès actif · renouveler avant le'),
      findsOneWidget,
    );
  });

  testWidgets('the card shows the end of the access', (tester) async {
    final server = FakeBankServer();
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: FakeAuthBrowser(server),
        store: _configuredStore({
          SecretKeys.sessionId: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
          SecretKeys.sessionValidUntil: '2027-05-20T10:00:00Z',
        }),
      ),
    );
    await _openSettings(tester);
    await tester.ensureVisible(find.byKey(const Key('settings.bank.renew')));

    expect(
      find.textContaining('Accès actif · renouveler avant le'),
      findsOneWidget,
    );
    expect(find.textContaining('2027'), findsWidgets);
    expect(find.byKey(const Key('settings.bank.renew')), findsOneWidget);
  });

  testWidgets('home alerts 7 days before the end of the access', (
    tester,
  ) async {
    final server = FakeBankServer();
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: FakeAuthBrowser(server),
        store: _configuredStore({
          SecretKeys.sessionId: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
          SecretKeys.sessionValidUntil: _validUntilIn(const Duration(days: 7)),
        }),
      ),
    );

    expect(find.byKey(const Key('home.bankExpiry')), findsOneWidget);
  });

  testWidgets('home has no alert 8 days before the end of the access', (
    tester,
  ) async {
    final server = FakeBankServer();
    await pumpApp(
      tester,
      overrides: bankConnectionOverrides(
        server: server,
        browser: FakeAuthBrowser(server),
        store: _configuredStore({
          SecretKeys.sessionId: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
          SecretKeys.sessionValidUntil: _validUntilIn(const Duration(days: 8)),
        }),
      ),
    );

    expect(find.byKey(const Key('home.bankExpiry')), findsNothing);
  });
}
