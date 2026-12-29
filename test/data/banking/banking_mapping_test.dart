import 'package:budget/data/banking/banking_mapping.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:drift/native.dart';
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

BankTransaction _map(Map<String, dynamic> json, {required String accountId}) =>
    mapBankTransaction(json, accountId: accountId)!;

Map<String, dynamic> _withoutReference(Map<String, dynamic> json) => {...json}
  ..remove('entry_reference')
  ..remove('transaction_id');

void main() {
  test('a debit becomes a negative amount in cents', () {
    final t = _map(_tx(), accountId: 'acc-uid-1');
    expect(t.amount.cents, -1234);
    expect(t.accountId, 'acc-uid-1');
  });

  test('a credit becomes a positive amount in cents', () {
    final t = _map(
      _tx(indicator: 'CRDT', amount: '1500.00'),
      accountId: 'a',
    );
    expect(t.amount, const Money(150000));
  });

  test('an amount with a single decimal keeps its cents', () {
    final t = _map(_tx(amount: '2.5'), accountId: 'a');
    expect(t.amount.cents, -250);
  });

  test('the date is transaction_date, then value_date, then booking_date', () {
    final all = _map(
      _tx(
        extra: {'value_date': '2026-11-27', 'transaction_date': '2026-11-25'},
      ),
      accountId: 'a',
    );
    final noTransactionDate = _map(
      _tx(extra: {'value_date': '2026-11-27'}),
      accountId: 'a',
    );
    final bookingOnly = _map(_tx(), accountId: 'a');

    expect(all.bookingDate, DateTime(2026, 11, 25));
    expect(noTransactionDate.bookingDate, DateTime(2026, 11, 27));
    expect(bookingOnly.bookingDate, DateTime(2026, 11, 26));
  });

  test('the reference is entry_reference, else transaction_id', () {
    final both = _map(_tx(extra: {'transaction_id': 'tid-9'}), accountId: 'a');
    final onlyId = _map(
      {
        ..._tx(extra: {'transaction_id': 'tid-9'}),
      }..remove('entry_reference'),
      accountId: 'a',
    );

    expect(both.reference, 'ref-1');
    expect(onlyId.reference, 'tid-9');
  });

  test('the label joins the remittance information', () {
    final t = _map(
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
    final t = _map(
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
    final t = _map(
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

  group('the provenance of the reference is kept', () {
    final cases = {
      'entry_reference': (_tx(), true),
      'entry_reference before transaction_id': (
        _tx(extra: {'transaction_id': 'tid-9'}),
        true,
      ),
      'transaction_id only': (
        _tx(extra: {'transaction_id': 'tid-9'})..remove('entry_reference'),
        false,
      ),
      'neither': (_withoutReference(_tx()), false),
    };
    for (final MapEntry(key: name, value: (json, isEntry)) in cases.entries) {
      test('$name: read by the mapping, and stored with the line', () async {
        final line = _map(json, accountId: 'acc-1');
        expect(line.isEntryReference, isEntry);

        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        await DriftAccountRepository(db).add(
          const Account(
            id: 'acc-1',
            name: 'Compte joint',
            shortName: 'Joint',
            number: '0000',
            kind: AccountKind.joint,
            colorRef: ColorRef.palette(0),
            openingBalance: Money(0),
          ),
        );
        final repository = DriftBankSyncRepository(db);
        await repository.importNew([line]);

        final stored = (await repository.known('acc-1')).single;
        expect(stored.isEntryReference, isEntry);
      });
    }
  });

  group('without entry_reference nor transaction_id', () {
    String ref(Map<String, dynamic> json, {String accountId = 'a'}) =>
        mapBankTransaction(
          _withoutReference(json),
          accountId: accountId,
        )!.reference;

    test('a fallback reference is computed', () {
      expect(ref(_tx()), isNotEmpty);
    });

    test('the reference starts with budget-fallback:', () {
      expect(ref(_tx()), startsWith('budget-fallback:'));
    });

    test('the same input gives the same reference', () {
      expect(ref(_tx()), ref(_tx()));
    });

    test('another account, date, amount or label gives another one', () {
      final base = ref(
        _tx(
          extra: {
            'remittance_information': ['CB CAFE'],
          },
        ),
      );
      expect(
        ref(
          _tx(
            extra: {
              'remittance_information': ['CB CAFE'],
            },
          ),
          accountId: 'b',
        ),
        isNot(base),
      );
      expect(
        ref(
          _tx(
            extra: {
              'remittance_information': ['CB CAFE'],
              'booking_date': '2026-11-27',
            },
          ),
        ),
        isNot(base),
      );
      expect(
        ref(
          _tx(
            amount: '8.51',
            extra: {
              'remittance_information': ['CB CAFE'],
            },
          ),
        ),
        isNot(base),
      );
      expect(
        ref(
          _tx(
            extra: {
              'remittance_information': ['CB THE'],
            },
          ),
        ),
        isNot(base),
      );
    });
  });

  test('a transaction without any date is ignored (null)', () {
    final json = _tx()..remove('booking_date');
    expect(mapBankTransaction(json, accountId: 'a'), isNull);
  });

  group('preferred balance', () {
    Money amount(int cents) => Money(cents);
    ({String type, Money amount}) b(String type, int cents) =>
        (type: type, amount: amount(cents));

    test('CLBD wins, then ITBD, CLAV, ITAV, XPCD', () {
      final all = [
        b('XPCD', 5),
        b('ITAV', 4),
        b('CLAV', 3),
        b('ITBD', 2),
        b('CLBD', 1),
      ];
      expect(preferredBankBalance(all), amount(1));
      expect(preferredBankBalance(all.sublist(0, 4)), amount(2));
      expect(preferredBankBalance(all.sublist(0, 3)), amount(3));
      expect(preferredBankBalance(all.sublist(0, 2)), amount(4));
      expect(preferredBankBalance(all.sublist(0, 1)), amount(5));
    });

    test('other types are not used: no comparison', () {
      final others = [
        for (final t in const [
          'FWAV',
          'INFO',
          'OPAV',
          'OPBD',
          'OTHR',
          'PRCD',
          'VALU',
        ])
          b(t, 100),
      ];
      expect(preferredBankBalance(others), isNull);
      expect(
        preferredBankBalance(const <({String type, Money amount})>[]),
        isNull,
      );
    });
  });
}
