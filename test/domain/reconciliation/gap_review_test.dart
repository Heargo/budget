import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/gap_review.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';

const _acc = 'acc-checking';
final _today = DateTime(2026, 11, 27);

BankTransaction _bank(
  String ref,
  DateTime date,
  int cents,
  String label, {
  String accountId = _acc,
}) => BankTransaction(
  reference: ref,
  accountId: accountId,
  bookingDate: date,
  amount: Money(cents),
  rawLabel: label,
);

Transaction _entry(
  String id,
  DateTime date,
  int cents,
  String label, {
  String accountId = _acc,
  String? bankReference,
  TransactionSource? source,
}) => Transaction(
  id: id,
  accountId: accountId,
  date: date,
  amount: Money(cents),
  label: label,
  source:
      source ??
      (bankReference == null
          ? TransactionSource.manual
          : TransactionSource.matched),
  bankReference: bankReference,
);

GapReview _point(
  List<Transaction> entries,
  List<BankTransaction> bank, {
  DateTime? from,
  DateTime? today,
  int toleranceDays = 7,
  Set<(String, String)> rejected = const {},
}) => pointAccount(
  accountId: _acc,
  entries: entries,
  bank: bank,
  from: from ?? DateTime(2026, 11, 1),
  today: today ?? _today,
  toleranceDays: toleranceDays,
  rejected: rejected,
);

// Mockup data (`?screen=gap`): day offsets are relative to 27/11/2026.
DateTime _d(int offset) => DateTime(2026, 11, 27 + offset);

final _mockEntries = [
  _entry('a1', _d(-26), 265000, 'Salaire', bankReference: 'b1'),
  _entry('a2', _d(-24), -89000, 'Loyer', bankReference: 'b2'),
  _entry('a3', _d(-19), -8640, 'Navigo', bankReference: 'b3'),
  _entry('a4', _d(-16), -3499, 'Amazon'),
  _entry('a5', _d(-15), -950, 'Kebab'),
  _entry('a6', _d(-14), -1890, 'Pharmacie'),
  _entry('a7', _d(-10), -6215, 'Carrefour'),
  _entry('a8', _d(-7), -1450, 'Resto midi'),
  _entry('a9', _d(-2), -2730, 'Courses Lidl'),
  _entry('a10', _d(-1), -1200, 'Cinéma'),
  _entry('a11', _d(-57), 265000, 'Salaire', bankReference: 'b12'),
  _entry('a12', _d(-55), -89000, 'Loyer', bankReference: 'b13'),
];

final _mockBank = [
  _bank('b1', _d(-26), 265000, 'VIR SEPA SALAIRE ACME'),
  _bank('b2', _d(-24), -89000, 'PRLV SEPA LOYER SCI'),
  _bank('b3', _d(-19), -8640, 'PRLV NAVIGO ANNUEL'),
  _bank('b4', _d(-12), -3499, 'CB AMAZON PAYMENTS'),
  _bank('b5', _d(-11), -1890, 'CB PHARMACIE DU PARC'),
  _bank('b6', _d(-8), -6215, 'CB CARREFOUR CITY'),
  _bank('b7', _d(-6), -1450, 'CB SUMUP *CHEZ PAUL'),
  _bank('b8', _d(-9), -680, 'CB BOULANGERIE MARIE'),
  _bank('b9', _d(-13), -5840, 'CB TOTAL ACCESS'),
  _bank('b10', _d(-17), -2320, 'CB PICARD'),
  _bank('b11', _d(-30), -4500, 'CB DECATHLON'),
  _bank('b12', _d(-57), 265000, 'VIR SEPA SALAIRE ACME'),
  _bank('b13', _d(-55), -89000, 'PRLV SEPA LOYER SCI'),
];

void main() {
  group('pointAccount classification', () {
    test('an entry linked by bankReference is confirmed at any offset', () {
      final review = _point(
        [
          _entry(
            'e1',
            DateTime(2026, 11, 1),
            -5000,
            'Dentiste',
            bankReference: 'r1',
          ),
        ],
        [_bank('r1', DateTime(2026, 11, 20), -5000, 'CB DR MARTIN')],
      );
      expect(review.confirmed, hasLength(1));
      expect(review.confirmed.single.entry.id, 'e1');
      expect(review.confirmed.single.bank.reference, 'r1');
      expect(review.pointed, isEmpty);
      expect(review.missingInApp, isEmpty);
      expect(review.absentFromBank, isEmpty);
    });

    test('same amount and close label two days apart is pointed', () {
      final review = _point(
        [_entry('e1', DateTime(2026, 11, 17), -6215, 'Carrefour')],
        [_bank('r1', DateTime(2026, 11, 19), -6215, 'CB CARREFOUR CITY')],
      );
      expect(review.pointed, hasLength(1));
      expect(review.pointed.single.entry.id, 'e1');
      expect(review.pointed.single.bank.reference, 'r1');
      expect(review.pointed.single.offsetDays, 2);
      expect(review.toConfirm, isEmpty);
      expect(review.missingInApp, isEmpty);
      expect(review.absentFromBank, isEmpty);
    });

    test('tolerance 3 leaves Amazon missing 4 days away, 7 points it', () {
      final entries = [_entry('e1', DateTime(2026, 11, 11), -3499, 'Amazon')];
      final bank = [
        _bank('r1', DateTime(2026, 11, 15), -3499, 'CB AMAZON PAYMENTS'),
      ];
      final narrow = _point(entries, bank, toleranceDays: 3);
      expect(narrow.pointed, isEmpty);
      expect(narrow.missingInApp, hasLength(1));
      expect(narrow.missingInApp.single.bank.reference, 'r1');
      expect(narrow.missingInApp.single.nearestEntry?.id, 'e1');
      expect(narrow.missingInApp.single.nearestEntryDays, 4);
      expect(narrow.absentFromBank.map((e) => e.id), ['e1']);

      final wide = _point(entries, bank);
      expect(wide.pointed, hasLength(1));
      expect(wide.missingInApp, isEmpty);
      expect(wide.absentFromBank, isEmpty);
    });

    test(
      'a missing bank transaction has no nearest entry when none exists',
      () {
        final review = _point([], [
          _bank('r1', DateTime(2026, 11, 15), -3499, 'CB AMAZON PAYMENTS'),
        ]);
        expect(review.missingInApp.single.nearestEntry, isNull);
        expect(review.missingInApp.single.nearestEntryDays, isNull);
      },
    );

    test(
      'same amount with a different label is to confirm, until rejected',
      () {
        final entries = [
          _entry('e1', DateTime(2026, 11, 20), -1450, 'Resto midi'),
        ];
        final bank = [
          _bank('r1', DateTime(2026, 11, 21), -1450, 'CB SUMUP *CHEZ PAUL'),
        ];
        final review = _point(entries, bank);
        expect(review.toConfirm, hasLength(1));
        expect(review.toConfirm.single.entry.id, 'e1');
        expect(review.toConfirm.single.bank.reference, 'r1');
        expect(review.toConfirm.single.offsetDays, 1);
        expect(review.pointed, isEmpty);

        final refused = _point(entries, bank, rejected: {('e1', 'r1')});
        expect(refused.toConfirm, isEmpty);
        expect(refused.missingInApp.map((m) => m.bank.reference), ['r1']);
        expect(refused.absentFromBank.map((e) => e.id), ['e1']);
      },
    );

    test(
      'the closest of two identical entries is pointed, the other stays free',
      () {
        final review = _point(
          [
            _entry('far', DateTime(2026, 11, 17), -1000, 'Boulangerie'),
            _entry('near', DateTime(2026, 11, 19), -1000, 'Boulangerie'),
          ],
          [_bank('r1', DateTime(2026, 11, 20), -1000, 'CB BOULANGERIE')],
          today: DateTime(2026, 12, 10),
        );
        expect(review.pointed.single.entry.id, 'near');
        expect(review.pointed.single.offsetDays, 1);
        expect(review.absentFromBank.map((e) => e.id), ['far']);
        expect(review.missingInApp, isEmpty);
      },
    );

    test('unpaired entries: recent ones are pending, older ones absent', () {
      final review = _point([
        _entry('e25', DateTime(2026, 11, 25), -2730, 'Courses Lidl'),
        _entry('e26', DateTime(2026, 11, 26), -1200, 'Cinéma'),
        _entry('e12', DateTime(2026, 11, 12), -950, 'Kebab'),
      ], []);
      expect(
        review.pendingAtBank.map((e) => e.id),
        unorderedEquals(['e25', 'e26']),
      );
      expect(review.absentFromBank.map((e) => e.id), ['e12']);
    });

    test('pending threshold is 5 days, whatever the tolerance', () {
      List<String> ids(List<Transaction> l) => l.map((e) => e.id).toList();
      final sixDays = [_entry('e6', DateTime(2026, 11, 21), -1000, 'Kebab')];
      for (final tol in [7, 15]) {
        final r = _point(sixDays, [], toleranceDays: tol);
        expect(ids(r.absentFromBank), ['e6'], reason: 'tolerance $tol');
        expect(r.pendingAtBank, isEmpty, reason: 'tolerance $tol');
      }
      final fourDays = _point(
        [_entry('e4', DateTime(2026, 11, 23), -1000, 'Kebab')],
        [],
        toleranceDays: 3,
      );
      expect(ids(fourDays.pendingAtBank), ['e4']);
      expect(fourDays.absentFromBank, isEmpty);
      final fiveDays = _point([
        _entry('e5', DateTime(2026, 11, 22), -1000, 'Kebab'),
      ], []);
      expect(ids(fiveDays.pendingAtBank), ['e5']);
      expect(fiveDays.absentFromBank, isEmpty);
    });

    test('the oldest bank transaction claims a contested entry', () {
      final review = _point(
        [_entry('e1', DateTime(2026, 11, 11), -1000, 'Boulangerie')],
        [
          _bank('new', DateTime(2026, 11, 12), -1000, 'CB BOULANGERIE'),
          _bank('old', DateTime(2026, 11, 10), -1000, 'CB BOULANGERIE'),
        ],
      );
      expect(review.pointed.single.bank.reference, 'old');
      expect(review.missingInApp.map((m) => m.bank.reference), ['new']);
      expect(review.absentFromBank, isEmpty);
    });

    test('other accounts and dates outside the period are ignored', () {
      final review = _point(
        [
          _entry(
            'other',
            DateTime(2026, 11, 12),
            -950,
            'Kebab',
            accountId: 'acc-savings',
          ),
          _entry('before', DateTime(2026, 10, 31), -950, 'Kebab'),
          _entry('first', DateTime(2026, 11, 1), -700, 'Café'),
          _entry('last', DateTime(2026, 11, 27), -300, 'Pain'),
          _entry('future', DateTime(2026, 11, 28), -300, 'Pain'),
        ],
        [
          _bank(
            'x1',
            DateTime(2026, 11, 12),
            -1111,
            'CB AUTRE',
            accountId: 'acc-savings',
          ),
          _bank('x2', DateTime(2026, 10, 31), -2222, 'CB AVANT'),
        ],
      );
      expect(review.missingInApp, isEmpty);
      expect(review.absentFromBank.map((e) => e.id), ['first']);
      expect(review.pendingAtBank.map((e) => e.id), ['last']);
      expect(review.confirmed, isEmpty);
    });
  });

  group('pointAccount breakdown on the mockup data', () {
    test('November: gap +84.60 = missing + absent + pending + before', () {
      final review = _point(_mockEntries, _mockBank);
      expect(review.confirmed, hasLength(3));
      expect(
        review.pointed.map((p) => p.entry.id),
        unorderedEquals(['a4', 'a6', 'a7']),
      );
      expect(review.toConfirm.map((p) => p.entry.id), ['a8']);
      expect(
        review.missingInApp.map((m) => m.bank.reference),
        unorderedEquals(['b8', 'b9', 'b10']),
      );
      expect(review.absentFromBank.map((e) => e.id), ['a5']);
      expect(
        review.pendingAtBank.map((e) => e.id),
        unorderedEquals(['a9', 'a10']),
      );

      final b = review.breakdown(
        appBalance: const Money(214862),
        bankBalance: const Money(206402),
      );
      expect(b.gap, const Money(8460));
      expect(b.missing, const Money(8840));
      expect(b.absent, const Money(-950));
      expect(b.pending, const Money(-3930));
      expect(b.beforePeriod, const Money(4500));
      expect(b.isExplained, isFalse);
    });

    test('since 1 October: nothing before the period, missing +133.40', () {
      final review = _point(
        _mockEntries,
        _mockBank,
        from: DateTime(2026, 10, 1),
      );
      final b = review.breakdown(
        appBalance: const Money(214862),
        bankBalance: const Money(206402),
      );
      expect(b.gap, const Money(8460));
      expect(b.missing, const Money(13340));
      expect(b.absent, const Money(-950));
      expect(b.pending, const Money(-3930));
      expect(b.beforePeriod, const Money(0));
    });

    test('only pending entries left explains the gap', () {
      final review = _point([
        _entry('e1', DateTime(2026, 11, 25), -3930, 'Courses Lidl'),
      ], []);
      final b = review.breakdown(
        appBalance: const Money(100000),
        bankBalance: const Money(103930),
      );
      expect(b.gap, const Money(-3930));
      expect(b.pending, const Money(-3930));
      expect(b.beforePeriod, const Money(0));
      expect(b.isExplained, isTrue);
    });

    test('a remaining pair to confirm leaves the gap unexplained', () {
      final review = _point(
        [_entry('e1', DateTime(2026, 11, 20), -1450, 'Resto midi')],
        [_bank('r1', DateTime(2026, 11, 21), -1450, 'CB SUMUP *CHEZ PAUL')],
      );
      final b = review.breakdown(
        appBalance: const Money(100000),
        bankBalance: const Money(100000),
      );
      expect(b.gap, const Money(0));
      expect(b.beforePeriod, const Money(0));
      expect(b.isExplained, isFalse);
    });
  });
}
