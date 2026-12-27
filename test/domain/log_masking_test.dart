import 'package:budget/domain/log_masking.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a JWT is masked', () {
    const jwt =
        'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJlbmFibGViYW5raW5nLmNvbSJ9.c2lnbmF0dXJl';

    final masked = maskSensitive('Signed $jwt for the bank');

    expect(masked, isNot(contains('eyJ')));
    expect(masked, startsWith('Signed '));
    expect(masked, endsWith(' for the bank'));
  });

  test('a Bearer token is masked', () {
    final masked = maskSensitive('Header was Bearer abc.DEF-123_xyz done');

    expect(masked, isNot(contains('abc.DEF-123_xyz')));
    expect(masked, contains('done'));
  });

  test('a UUID is masked', () {
    final masked = maskSensitive(
      'session aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee opened',
    );

    expect(masked, isNot(contains('aaaaaaaa')));
    expect(masked, isNot(contains('eeeeeeeeeeee')));
    expect(masked, contains('opened'));
  });

  test('an IBAN is masked, with or without spaces', () {
    final masked = maskSensitive(
      'FR7630006000011234567890189 and FR76 3000 6000 0112 3456 7890 189',
    );

    expect(masked, isNot(contains('3000')));
    expect(masked, isNot(contains('7890189')));
    expect(masked, isNot(contains('FR76')));
  });

  test('a run of 6 digits or more is masked, 5 digits are kept', () {
    final masked = maskSensitive('ref 1234567 and code 12345');

    expect(masked, isNot(contains('1234567')));
    expect(masked, contains('12345'));
  });

  test('decimal amounts are masked, with a dot or a comma', () {
    final masked = maskSensitive('paid 12.34 then 1500,00 EUR');

    expect(masked, isNot(contains('12.34')));
    expect(masked, isNot(contains('1500,00')));
    expect(masked, isNot(contains('34')));
    expect(masked, contains('EUR'));
  });

  test('a query string is masked', () {
    final masked = maskSensitive(
      'Callback fr.heargo.budget://bank-callback?code=abc123&state=xyz789 ok',
    );

    expect(masked, isNot(contains('abc123')));
    expect(masked, isNot(contains('xyz789')));
    expect(masked, isNot(contains('code=')));
    expect(masked, contains('fr.heargo.budget://bank-callback'));
  });

  test('a continuation key in a request path is masked', () {
    final masked = maskSensitive(
      'GET /accounts/{id}/transactions?'
      'continuation_key=key-page-2 200',
    );

    expect(masked, isNot(contains('key-page-2')));
    expect(masked, contains('/accounts/{id}/transactions'));
  });

  test('a template with counts, statuses and durations is left intact', () {
    const template = 'GET /accounts/{id}/transactions 200 in 35 ms';
    const sync = 'Sync finished: imported 4, matched 1 in 120 ms';
    const error = 'PlatformException KEYSTORE_FAILURE (BankAuthExpired)';

    expect(maskSensitive(template), template);
    expect(maskSensitive(sync), sync);
    expect(maskSensitive(error), error);
  });
}
