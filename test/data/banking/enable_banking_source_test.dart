import 'package:budget/data/banking/enable_banking_source.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/enable_banking_sync_setup.dart';

final _from = DateTime(2026, 10, 28);
final _to = DateTime(2026, 11, 27, 10);

EnableBankingSource _source(
  SyncBankServer server, {
  bool authAccepted = true,
}) => EnableBankingSource(
  client: syncClient(server, authAccepted: authAccepted),
  store: connectedStore(),
);

void main() {
  test('fetchTransactions returns the linked account bookings across '
      'pages, on the app account', () async {
    final server = SyncBankServer();

    final fetched = await _source(server)
        .fetchTransactions(syncAccountId, _from, _to);

    expect(fetched.map((t) => t.reference), [
      'ref-1',
      'ref-2',
      'ref-3',
      'ref-4',
    ]);
    expect(fetched.map((t) => t.amount), [
      const Money(-1234),
      const Money(150000),
      const Money(-6700),
      const Money(-420),
    ]);
    expect(fetched.every((t) => t.accountId == syncAccountId), isTrue);
    expect(
      server.paths.every((p) => p == '/accounts/acc-uid-1/transactions'),
      isTrue,
    );
  });

  test('an account with no link is not fetched', () async {
    final server = SyncBankServer();

    final fetched = await _source(server)
        .fetchTransactions('acc-current', _from, _to);

    expect(fetched, isEmpty);
    expect(server.sent, isEmpty);
  });

  test('fetchBalance reads the CLBD balance', () async {
    final server = SyncBankServer();

    final balance = await _source(server).fetchBalance(syncAccountId);

    expect(balance, const Money(250050));
    expect(server.paths, ['/accounts/acc-uid-1/balances']);
  });

  test('fetchBalance falls back to ITAV without CLBD', () async {
    final server = SyncBankServer(
      balancesJson:
          '{"balances": [{"balance_amount": {"currency": "EUR", '
          '"amount": "2400.00"}, "balance_type": "ITAV"}]}',
    );

    expect(
      await _source(server).fetchBalance(syncAccountId),
      const Money(240000),
    );
  });

  test(
    'a refused authentication surfaces as AuthDenied, nothing sent',
    () async {
      final server = SyncBankServer();

      await expectLater(
        _source(
          server,
          authAccepted: false,
        ).fetchTransactions(syncAccountId, _from, _to),
        throwsA(isA<AuthDenied>()),
      );
      expect(server.sent, isEmpty);
    },
  );

  test('a 401 surfaces as BankAuthExpired', () async {
    final server = SyncBankServer()
      ..unauthorized.add('/accounts/acc-uid-1/transactions');

    await expectLater(
      _source(server).fetchTransactions(syncAccountId, _from, _to),
      throwsA(isA<BankAuthExpired>()),
    );
  });
}
