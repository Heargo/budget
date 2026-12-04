import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/bank_status.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 11, 27);
final _coverage = DateTime(2026, 10, 28);

Transaction _entry(
  String id,
  DateTime date,
  int cents, {
  String accountId = 'acc-current',
  String? bankReference,
  TransactionSource source = TransactionSource.manual,
}) => Transaction(
  id: id,
  accountId: accountId,
  date: date,
  amount: Money(cents),
  label: id,
  source: source,
  bankReference: bankReference,
);

BankStatus? _status(
  Transaction e, {
  bool accountLinked = true,
  DateTime? coverageStart,
}) => bankStatus(
  e,
  accountLinked: accountLinked,
  coverageStart: coverageStart ?? _coverage,
  today: _today,
);

BankTransaction _bank(String ref, DateTime date, int cents) => BankTransaction(
  reference: ref,
  accountId: 'acc-current',
  bookingDate: date,
  amount: Money(cents),
  rawLabel: ref,
);

void main() {
  group('bankStatus', () {
    test('unlinked entry of 5 days ago is pending', () {
      expect(
        _status(_entry('e', DateTime(2026, 11, 22), -1000)),
        BankStatus.pending,
      );
    });

    test('unlinked entry of today is pending', () {
      expect(_status(_entry('e', _today, -1000)), BankStatus.pending);
    });

    test('unlinked entry of 6 days ago is absent', () {
      expect(
        _status(_entry('e', DateTime(2026, 11, 21), -1000)),
        BankStatus.absent,
      );
    });

    test('entry with a bank reference is linked', () {
      expect(
        _status(
          _entry(
            'e',
            DateTime(2026, 11, 10),
            -1000,
            bankReference: 'b1',
            source: TransactionSource.matched,
          ),
        ),
        BankStatus.linked,
      );
    });

    test('adjustment has no status', () {
      expect(
        _status(
          _entry(
            'e',
            DateTime(2026, 11, 10),
            -1000,
            source: TransactionSource.adjustment,
          ),
        ),
        isNull,
      );
    });

    test('future entry has no status', () {
      expect(_status(_entry('e', DateTime(2026, 11, 28), -1000)), isNull);
    });

    test('entry of an unlinked account has no status', () {
      expect(
        _status(
          _entry('e', DateTime(2026, 11, 10), -1000),
          accountLinked: false,
        ),
        isNull,
      );
    });

    test('entry before the coverage start has no status', () {
      expect(_status(_entry('e', DateTime(2026, 10, 27), -1000)), isNull);
    });

    test('no known bank transaction means no status', () {
      expect(
        bankStatus(
          _entry('e', DateTime(2026, 11, 10), -1000),
          accountLinked: true,
          coverageStart: null,
          today: _today,
        ),
        isNull,
      );
    });

    test('unlinked imported entry has no status', () {
      expect(
        _status(
          _entry(
            'e',
            DateTime(2026, 11, 10),
            -1000,
            source: TransactionSource.imported,
          ),
        ),
        isNull,
      );
    });
  });

  group('bestMatch', () {
    test('keeps the entry of the previous month within 3 days', () {
      final gym = _entry('gym', DateTime(2026, 10, 31), -2990);
      final found = bestMatch(
        _bank('PRLV BASIC FIT', DateTime(2026, 11, 2), -2990),
        [gym],
      );
      expect(found?.id, 'gym');
    });

    test('ignores an entry 5 days away', () {
      final drive = _entry('drive', DateTime(2026, 11, 17), -6130);
      expect(
        bestMatch(_bank('CB LECLERC DRIVE', DateTime(2026, 11, 22), -6130), [
          drive,
        ]),
        isNull,
      );
    });

    test('accepts exactly 3 days, refuses 4', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -500);
      expect(
        bestMatch(bank, [_entry('e3', DateTime(2026, 11, 13), -500)])?.id,
        'e3',
      );
      expect(
        bestMatch(bank, [_entry('e3', DateTime(2026, 11, 7), -500)])?.id,
        'e3',
      );
      expect(
        bestMatch(bank, [_entry('e4', DateTime(2026, 11, 14), -500)]),
        isNull,
      );
    });

    test('prefers the entry at 1 day over the one at 2 days', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -500);
      final found = bestMatch(bank, [
        _entry('two', DateTime(2026, 11, 8), -500),
        _entry('one', DateTime(2026, 11, 11), -500),
      ]);
      expect(found?.id, 'one');
    });

    test('keeps the most recent on a tie', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -500);
      final found = bestMatch(bank, [
        _entry('before', DateTime(2026, 11, 9), -500),
        _entry('after', DateTime(2026, 11, 11), -500),
      ]);
      expect(found?.id, 'after');
    });

    test('different amount matches nothing', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -4500);
      expect(
        bestMatch(bank, [_entry('e', DateTime(2026, 11, 10), -5400)]),
        isNull,
      );
    });

    test('sign matters', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -500);
      expect(
        bestMatch(bank, [_entry('e', DateTime(2026, 11, 10), 500)]),
        isNull,
      );
    });

    test('may keep an entry already linked or from another account', () {
      final bank = _bank('b', DateTime(2026, 11, 10), -500);
      final linked = _entry(
        'linked',
        DateTime(2026, 11, 10),
        -500,
        bankReference: 'other',
        source: TransactionSource.matched,
      );
      final joint = _entry(
        'joint',
        DateTime(2026, 11, 9),
        -500,
        accountId: 'acc-joint',
      );
      expect(bestMatch(bank, [joint, linked])?.id, 'linked');
      expect(bestMatch(bank, [joint])?.id, 'joint');
    });
  });

  group('bankCounts on the mockup current account', () {
    // Compte courant of docs/product/maquette/index.html, today = 27/11/2026.
    DateTime day(int offset) => DateTime(2026, 11, 27 + offset);
    final entries = [
      _entry('t1', day(0), -420),
      _entry('t2', day(-1), -2340, bankReference: 'k3'),
      _entry('t3', day(-1), -4500),
      _entry('t5', day(-2), -1099),
      _entry('t6', day(-3), 1850, bankReference: 'k6'),
      _entry('t8', day(-4), -30000, bankReference: 'k8'),
      _entry('t9', day(-6), -3875, source: TransactionSource.imported),
      _entry('t10', day(-19), -8640, bankReference: 'k11'),
      _entry('t11', day(-24), -89000, bankReference: 'k12'),
      _entry('t12', day(-26), 265000, bankReference: 'k14'),
      _entry('t13', day(-27), -2990),
    ];
    final bank = [
      _bank('k1', day(0), -6700),
      _bank('k2', day(0), -1099),
      _bank('k3', day(-1), -2340),
      _bank('k4', day(-1), -5400),
      _bank('k6', day(-2), 1850),
      _bank('k8', day(-4), -30000),
      _bank('k9', day(-4), -3875),
      _bank('k11', day(-19), -8640),
      _bank('k12', day(-24), -89000),
      _bank('k13', day(-25), -2990),
      _bank('k14', day(-26), 265000),
    ];

    test(
      '3 pending, 5 unentered, and nothing absent under the ticket rules',
      () {
        // The mockup counts 2 absent (the imported Monoprix and Salle de sport,
        // from before the first bank transaction); the ticket rules give no
        // status to either, hence 0.
        final counts = bankCounts(entries, bank, today: _today);
        expect(counts.pending, 3);
        expect(counts.absent, 0);
        expect(counts.unentered, 5);
      },
    );
  });

  group('bankCounts absent', () {
    test('counts an unlinked manual entry of 6 days ago as absent', () {
      final counts = bankCounts(
        [_entry('old', DateTime(2026, 11, 21), -1000)],
        [_bank('k1', DateTime(2026, 11, 5), -2500)],
        today: _today,
      );
      expect(counts.absent, 1);
      expect(counts.pending, 0);
      expect(counts.unentered, 1);
    });
  });
}
