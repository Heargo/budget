import 'dart:convert';

import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/enable_banking_client.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'bank_access_setup.dart';
import 'enable_banking_fixtures.dart';
import 'fake_certificate_sharer.dart';
import 'fake_secret_store.dart';
import 'pump_app.dart';

/// The app account linked to the bank account `acc-uid-1` in these tests.
const syncAccountId = 'acc-bank';

const _emptyPage = '{"transactions": [], "continuation_key": null}';

/// Enable Banking for the sync: the recorded transaction pages and balances
/// for `acc-uid-1`, an empty account `acc-uid-2`. [unauthorized] holds the
/// paths answered with a 401.
class SyncBankServer {
  SyncBankServer({this.balancesJson, this.transactionsJson}) {
    client = MockClient((request) async {
      sent.add(request);
      final path = request.url.path;
      if (unauthorized.contains(path)) return http.Response('{}', 401);
      final failure = failures[path];
      if (failure != null) {
        return http.Response(
          failure.body,
          failure.status,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      final json = switch ((request.method, path)) {
        ('GET', '/accounts/acc-uid-1/transactions')
            when transactionsJson != null =>
          transactionsJson,
        ('GET', '/accounts/acc-uid-1/transactions') =>
          switch (request.url.queryParameters['continuation_key']) {
            null => enableBankingFixture('transactions_page1'),
            'key-page-2' => enableBankingFixture('transactions_page2'),
            _ => enableBankingFixture('transactions_page3'),
          },
        ('GET', '/accounts/acc-uid-2/transactions') => _emptyPage,
        ('GET', '/accounts/acc-uid-1/balances') =>
          balancesJson ?? enableBankingFixture('balances'),
        ('GET', '/accounts/acc-uid-2/balances') =>
          '{"balances": [{"balance_amount": {"currency": "EUR", '
              '"amount": "0.00"}, "balance_type": "CLBD"}]}',
        _ => null,
      };
      if (json == null) return http.Response('{}', 404);
      return http.Response(
        json,
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
  }

  /// Replaces the balances answered for `acc-uid-1`.
  final String? balancesJson;

  /// Replaces the (single) page of transactions answered for `acc-uid-1`.
  final String? transactionsJson;

  /// Paths answered with a given status and body instead of the fixtures.
  final Map<String, ({int status, String body})> failures = {};
  final Set<String> unauthorized = {};
  final List<http.Request> sent = [];
  late final MockClient client;

  List<String> get paths => [for (final r in sent) r.url.path];
}

/// The secrets of a connected bank: session, links `uid` → app account.
FakeSecretStore connectedStore({
  Map<String, String> links = const {'acc-uid-1': syncAccountId},
  String validUntil = '2027-05-20T10:00:00Z',
}) => FakeSecretStore({
  SecretKeys.applicationId: testApplicationId,
  SecretKeys.sessionId: 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
  SecretKeys.sessionValidUntil: validUntil,
  SecretKeys.bankName: 'Banque Exemple',
  SecretKeys.bankCountry: 'FR',
  SecretKeys.linkedAccounts: jsonEncode(links),
});

/// An [EnableBankingClient] on [server], signing with [key].
EnableBankingClient syncClient(
  SyncBankServer server, {
  bool authAccepted = true,
}) => EnableBankingClient(
  http: server.client,
  key: testBankingKey(authAccepted: authAccepted),
  applicationId: testApplicationId,
  clock: FixedClock(testNow),
);

/// The demo database plus the app account [syncAccountId], opened at
/// [openingCents] with no entry.
Future<AppDatabase> syncDatabase({required int openingCents}) async {
  final db = await demoDatabase();
  final container = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  await container
      .read(accountRepositoryProvider)
      .add(
        Account(
          id: syncAccountId,
          name: 'Compte banque',
          shortName: 'Banque',
          number: '0001',
          kind: AccountKind.current,
          colorRef: const ColorRef.palette(0),
          openingBalance: Money(openingCents),
        ),
      );
  container.dispose();
  return db;
}

/// A container whose `bankSourceProvider` is left to the app: the real source
/// on [server] and [store].
ProviderContainer syncContainer({
  required AppDatabase db,
  required SyncBankServer server,
  required FakeSecretStore store,
  bool authAccepted = true,
}) => ProviderContainer(
  overrides: [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(FixedClock(testNow)),
    ...bankAccessOverrides(
      key: testBankingKey(authAccepted: authAccepted),
      store: store,
      sharer: FakeCertificateSharer(),
    ),
    bankHttpClientProvider.overrideWithValue(server.client),
  ],
);
