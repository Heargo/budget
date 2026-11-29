import 'package:budget/data/banking/banking_mapping.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _tx({
  String indicator = 'DBIT',
  String amount = '12.34',
  Map<String, dynamic> extra = const {},
}) => {
  'entry_reference': 'ref-1',
  'transaction_amount': {'currency': 'EUR', 'amount': amount},
  'credit_debit_indicator': indicator,
  'booking_date': '2026-11-26',
  ...extra,
};

void main() {
  test('a debit becomes a negative amount in cents', () {
    final t = mapBankTransaction(_tx(), accountId: 'acc-uid-1');
    expect(t.amount.cents, -1234);
    expect(t.accountId, 'acc-uid-1');
  });

  test('a credit becomes a positive amount in cents', () {
    final t = mapBankTransaction(
      _tx(indicator: 'CRDT', amount: '1500.00'),
      accountId: 'a',
    );
    expect(t.amount, const Money(150000));
  });

  test('an amount with a single decimal keeps its cents', () {
    final t = mapBankTransaction(_tx(amount: '2.5'), accountId: 'a');
    expect(t.amount.cents, -250);
  });

  test('the date is transaction_date, then value_date, then booking_date', () {
    final all = mapBankTransaction(
      _tx(
        extra: {'value_date': '2026-11-27', 'transaction_date': '2026-11-25'},
      ),
      accountId: 'a',
    );
    final noTransactionDate = mapBankTransaction(
      _tx(extra: {'value_date': '2026-11-27'}),
      accountId: 'a',
    );
    final bookingOnly = mapBankTransaction(_tx(), accountId: 'a');

    expect(all.bookingDate, DateTime(2026, 11, 25));
    expect(noTransactionDate.bookingDate, DateTime(2026, 11, 27));
    expect(bookingOnly.bookingDate, DateTime(2026, 11, 26));
  });

  test('the reference is entry_reference, else transaction_id', () {
    final both = mapBankTransaction(
      _tx(extra: {'transaction_id': 'tid-9'}),
      accountId: 'a',
    );
    final onlyId = mapBankTransaction(
      {
        ..._tx(extra: {'transaction_id': 'tid-9'}),
      }..remove('entry_reference'),
      accountId: 'a',
    );

    expect(both.reference, 'ref-1');
    expect(onlyId.reference, 'tid-9');
  });

  test('the label joins the remittance information', () {
    final t = mapBankTransaction(
      _tx(
        extra: {
          'remittance_information': ['CB BOULANGERIE', '25/11'],
          'creditor': {'name': 'BOULANGERIE DUPONT'},
        },
      ),
      accountId: 'a',
    );
    expect(t.rawLabel, 'CB BOULANGERIE 25/11');
  });

  test('without remittance, a debit takes the creditor name', () {
    final t = mapBankTransaction(
      _tx(
        extra: {
          'creditor': {'name': 'BOULANGERIE DUPONT'},
          'debtor': {'name': 'MOI'},
        },
      ),
      accountId: 'a',
    );
    expect(t.rawLabel, 'BOULANGERIE DUPONT');
  });

  test('without remittance, a credit takes the debtor name', () {
    final t = mapBankTransaction(
      _tx(
        indicator: 'CRDT',
        extra: {
          'creditor': {'name': 'MOI'},
          'debtor': {'name': 'EMPLOYEUR SA'},
        },
      ),
      accountId: 'a',
    );
    expect(t.rawLabel, 'EMPLOYEUR SA');
  });
}
