import 'dart:convert';

import 'package:budget/data/banking/enable_banking_client.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../helpers/bank_access_setup.dart';
import '../../helpers/enable_banking_fixtures.dart';

final _clock = FixedClock(DateTime.utc(2026, 11, 27, 10));

http.Response _json(String body, [int status = 200]) => http.Response(
  body,
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

({EnableBankingClient client, List<http.Request> sent}) _setup(
  http.Response Function(http.Request) handler, {
  bool authAccepted = true,
}) {
  final sent = <http.Request>[];
  final mock = MockClient((request) async {
    sent.add(request);
    return handler(request);
  });
  final client = EnableBankingClient(
    http: mock,
    key: testBankingKey(authAccepted: authAccepted),
    applicationId: testApplicationId,
    clock: _clock,
  );
  return (client: client, sent: sent);
}

void _expectBearer(http.Request r) {
  final auth = r.headers['Authorization'] ?? r.headers['authorization'];
  expect(auth, startsWith('Bearer '));
  final jwt = auth!.substring('Bearer '.length);
  expect(jwt.split('.'), hasLength(3));
  final header = jsonDecode(
    utf8.decode(base64Url.decode(base64Url.normalize(jwt.split('.')[0]))),
  ) as Map<String, dynamic>;
  expect(header['kid'], testApplicationId);
}

void main() {
  test(
    'listAspsps asks /aspsps for the country and parses the banks',
    () async {
      final s = _setup((_) => _json(enableBankingFixture('aspsps')));

      final banks = await s.client.listAspsps('FR');

      final r = s.sent.single;
      expect(r.method, 'GET');
      expect(r.url.host, 'api.enablebanking.com');
      expect(r.url.path, '/aspsps');
      expect(r.url.queryParameters['country'], 'FR');
      _expectBearer(r);
      expect(banks.map((b) => b.name), ['Banque Exemple', 'Credit Fictif']);
      expect(banks.every((b) => b.country == 'FR'), isTrue);
      expect(banks.map((b) => b.maximumConsentValidity), [
        const Duration(days: 180),
        const Duration(days: 90),
      ]);
    },
  );

  test('startAuth posts /auth and returns the consent url', () async {
    final s = _setup((_) => _json(enableBankingFixture('auth')));

    final auth = await s.client.startAuth(
      aspspName: 'Banque Exemple',
      aspspCountry: 'FR',
      state: 'state-1',
      redirectUrl: 'fr.heargo.budget://bank-callback',
      maximumConsentValidity: const Duration(days: 180),
    );

    final r = s.sent.single;
    expect(r.method, 'POST');
    expect(r.url.path, '/auth');
    _expectBearer(r);
    final body = jsonDecode(r.body) as Map<String, dynamic>;
    expect(body['aspsp'], {'name': 'Banque Exemple', 'country': 'FR'});
    expect(body['state'], 'state-1');
    expect(body['redirect_url'], 'fr.heargo.budget://bank-callback');
    expect((body['access'] as Map)['valid_until'], '2027-05-26T10:00:00Z');
    expect(auth.url, 'https://bank.example.test/consent?id=abc123');
  });

  test(
    'createSession posts the code to /sessions and lists the accounts',
    () async {
      final s = _setup((_) => _json(enableBankingFixture('session')));

      final session = await s.client.createSession('code-42');

      final r = s.sent.single;
      expect(r.method, 'POST');
      expect(r.url.path, '/sessions');
      _expectBearer(r);
      expect(jsonDecode(r.body), {'code': 'code-42'});
      expect(session.sessionId, 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee');
      expect(session.accounts.map((a) => a.uid), ['acc-uid-1', 'acc-uid-2']);
    },
  );

  test('getSession gets /sessions/{id}', () async {
    final s = _setup((_) => _json(enableBankingFixture('session')));

    final session = await s.client.getSession('sess-7');

    final r = s.sent.single;
    expect(r.method, 'GET');
    expect(r.url.path, '/sessions/sess-7');
    _expectBearer(r);
    expect(session.accounts, hasLength(2));
  });

  test('getBalances gets /accounts/{uid}/balances', () async {
    final s = _setup((_) => _json(enableBankingFixture('balances')));

    final balances = await s.client.getBalances('acc-uid-1');

    final r = s.sent.single;
    expect(r.method, 'GET');
    expect(r.url.path, '/accounts/acc-uid-1/balances');
    _expectBearer(r);
    expect(balances.map((b) => b.amount.cents), [250050, 240000]);
    expect(balances.map((b) => b.type), ['CLBD', 'ITAV']);
  });

  test(
    'getTransactions follows continuation_key through the 3 pages',
    () async {
      final s = _setup((r) {
        return switch (r.url.queryParameters['continuation_key']) {
          null => _json(enableBankingFixture('transactions_page1')),
          'key-page-2' => _json(enableBankingFixture('transactions_page2')),
          'key-page-3' => _json(enableBankingFixture('transactions_page3')),
          _ => _json('{}', 400),
        };
      });

      final txs = await s.client.getTransactions(
        'acc-uid-1',
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 27),
      );

      expect(s.sent, hasLength(3));
      for (final r in s.sent) {
        expect(r.method, 'GET');
        expect(r.url.path, '/accounts/acc-uid-1/transactions');
        expect(r.url.queryParameters['date_from'], '2026-11-01');
        expect(r.url.queryParameters['date_to'], '2026-11-27');
        _expectBearer(r);
      }
      expect(txs.map((t) => t.reference), ['ref-1', 'ref-2', 'ref-3', 'ref-4']);
      expect(txs.map((t) => t.amount.cents), [-1234, 150000, -6700, -420]);
      expect(txs.every((t) => t.accountId == 'acc-uid-1'), isTrue);
    },
  );

  test('a refused authentication sends no request', () async {
    final s = _setup(
      (_) => _json(enableBankingFixture('aspsps')),
      authAccepted: false,
    );

    await expectLater(s.client.listAspsps('FR'), throwsA(isA<AuthDenied>()));
    expect(s.sent, isEmpty);
  });

  test('a 401 is BankAuthExpired', () async {
    final s = _setup((_) => _json('{"message":"expired"}', 401));
    await expectLater(
      s.client.getBalances('acc-uid-1'),
      throwsA(isA<BankAuthExpired>()),
    );
  });

  test('a 429 is BankRateLimited', () async {
    final s = _setup((_) => _json('{"message":"slow down"}', 429));
    await expectLater(
      s.client.getBalances('acc-uid-1'),
      throwsA(isA<BankRateLimited>()),
    );
  });

  test('a 5xx is BankUnavailable', () async {
    final s = _setup((_) => _json('{}', 503));
    await expectLater(
      s.client.getTransactions(
        'acc-uid-1',
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 27),
      ),
      throwsA(isA<BankUnavailable>()),
    );
  });

  test('a network failure is BankUnavailable', () async {
    final client = EnableBankingClient(
      http: MockClient((_) async => throw http.ClientException('offline')),
      key: testBankingKey(),
      applicationId: testApplicationId,
      clock: _clock,
    );
    await expectLater(client.listAspsps('FR'), throwsA(isA<BankUnavailable>()));
  });

  group('consent duration', () {
    Future<String> validUntilSent(Duration max) async {
      final s = _setup((_) => _json(enableBankingFixture('auth')));
      await s.client.startAuth(
        aspspName: 'Credit Fictif',
        aspspCountry: 'FR',
        state: 'state-1',
        redirectUrl: 'fr.heargo.budget://bank-callback',
        maximumConsentValidity: max,
      );
      final body = jsonDecode(s.sent.single.body) as Map<String, dynamic>;
      return (body['access'] as Map)['valid_until'] as String;
    }

    test('a bank capped at 90 days gets now + 90 days', () async {
      expect(
        await validUntilSent(const Duration(days: 90)),
        '2027-02-25T10:00:00Z',
      );
    });

    test('a bank above 180 days is capped at 180 days', () async {
      expect(
        await validUntilSent(const Duration(days: 365)),
        '2027-05-26T10:00:00Z',
      );
    });
  });

  group('getTransactions', () {
    Future<List<BankTransaction>> fetch(String fixture) {
      final s = _setup((_) => _json(enableBankingFixture(fixture)));
      return s.client.getTransactions(
        'acc-uid-1',
        from: DateTime(2026, 11),
        to: DateTime(2026, 11, 27),
      );
    }

    test('only booked transactions are imported', () async {
      final txs = await fetch('transactions_mixed_status');
      expect(txs.map((t) => t.reference), ['ref-booked']);
    });

    test('a transaction without any date is skipped, not fatal', () async {
      final txs = await fetch('transactions_no_date');
      expect(txs.map((t) => t.reference), ['ref-dated']);
    });

    test('a transaction without reference gets a stable one', () async {
      final first = await fetch('transactions_no_reference');
      final second = await fetch('transactions_no_reference');
      expect(first, hasLength(1));
      expect(first.single.reference, isNotEmpty);
      expect(first.single.reference, second.single.reference);
      expect(first.single.amount.cents, -850);
    });
  });

  group('error responses', () {
    test('400 EXPIRED_SESSION is BankAuthExpired', () async {
      final s = _setup(
        (_) => _json(enableBankingFixture('error_expired_session'), 400),
      );
      await expectLater(
        s.client.getBalances('acc-uid-1'),
        throwsA(isA<BankAuthExpired>()),
      );
    });

    test('404 SESSION_DOES_NOT_EXIST is BankAuthExpired', () async {
      final s = _setup(
        (_) => _json(enableBankingFixture('error_session_does_not_exist'), 404),
      );
      await expectLater(
        s.client.getSession('sess-7'),
        throwsA(isA<BankAuthExpired>()),
      );
    });

    test('ASPSP_RATE_LIMIT_EXCEEDED is BankRateLimited, whatever the '
        'status', () async {
      final s = _setup(
        (_) => _json(enableBankingFixture('error_aspsp_rate_limit'), 503),
      );
      await expectLater(
        s.client.getBalances('acc-uid-1'),
        throwsA(isA<BankRateLimited>()),
      );
    });

    test('another 400 error stays BankUnavailable', () async {
      final s = _setup(
        (_) => _json(enableBankingFixture('error_wrong_parameters'), 400),
      );
      await expectLater(
        s.client.getBalances('acc-uid-1'),
        throwsA(isA<BankUnavailable>()),
      );
    });
  });
}
