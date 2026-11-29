import 'package:budget/domain/labels/label_suggestions.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

// The entry is made on Friday 27 Nov 2026.
final _today = DateTime(2026, 11, 27);

var _seq = 0;

Transaction _tx(
  String label,
  DateTime date, {
  int cents = -1000,
  String category = 'cat-restaurants',
  TransactionSource source = TransactionSource.manual,
  String? transferId,
  String? id,
}) => Transaction(
  id: id ?? 'tx-${_seq++}',
  accountId: 'acc-current',
  date: date,
  amount: Money(cents),
  categoryId: category,
  label: label,
  source: source,
  transferId: transferId,
);

List<String> _suggest(
  List<Transaction> history, {
  int? amount,
  String text = '',
  String? editingId,
  DateTime? date,
}) => suggestLabels(
  history: history,
  categoryId: 'cat-restaurants',
  categoryName: 'Restaurants',
  amount: amount == null ? null : Money(amount),
  date: date ?? _today,
  text: text,
  editingId: editingId,
);

/// 20 Cantine at about 9 EUR Monday to Thursday, 12 Pizza Nonna at about
/// 18 EUR on Fridays, all in the last weeks before [_today].
List<Transaction> _lunchHistory() {
  final out = <Transaction>[];
  // Mondays to Thursdays, five weeks back from 23 Nov: 20 days.
  for (var week = 0; week < 5; week++) {
    for (var d = 0; d < 4; d++) {
      final date = DateTime(2026, 11, 23 - 7 * week + d);
      out.add(_tx('Cantine', date, cents: -900 - (d.isEven ? 0 : 50)));
    }
  }
  // Fridays, 12 weeks back from 20 Nov.
  for (var week = 0; week < 12; week++) {
    out.add(
      _tx(
        'Pizza Nonna',
        DateTime(2026, 11, 20 - 7 * week),
        cents: -1800 - (week.isEven ? 0 : 50),
      ),
    );
  }
  return out;
}

void main() {
  group('ranking by amount', () {
    test('9 EUR puts Cantine before Pizza Nonna', () {
      expect(_suggest(_lunchHistory(), amount: 900), [
        'Cantine',
        'Pizza Nonna',
      ]);
    });

    test('18 EUR puts Pizza Nonna before Cantine', () {
      expect(_suggest(_lunchHistory(), amount: 1800), [
        'Pizza Nonna',
        'Cantine',
      ]);
    });

    test('without an amount the frequency decides, not the magnitude', () {
      final history = [
        _tx('Gros', DateTime(2026, 11, 18), cents: -10000),
        _tx('Petit', DateTime(2026, 11, 18), cents: -100),
        _tx('Petit', DateTime(2026, 11, 18), cents: -100),
      ];
      expect(_suggest(history), ['Petit', 'Gros']);
      expect(_suggest(history, amount: 10000), ['Gros', 'Petit']);
    });
  });

  group('ranking by recency, weekday and month', () {
    test('at equal amount and count the same weekday comes first', () {
      // Zeta: Friday 13 Nov. Alpha: Wednesday 25 Nov, more recent.
      final history = [
        _tx('Alpha', DateTime(2026, 11, 25)),
        _tx('Zeta', DateTime(2026, 11, 13)),
      ];
      expect(_suggest(history, amount: 1000), ['Zeta', 'Alpha']);
    });

    test(
      'at equal amount and count the same month of the year comes first',
      () {
        // Zeta: Wednesday 26 Nov 2025 (same month, a year ago).
        // Alpha: Wednesday 25 Mar 2026, more recent, other month.
        final history = [
          _tx('Alpha', DateTime(2026, 3, 25)),
          _tx('Zeta', DateTime(2025, 11, 26)),
        ];
        expect(_suggest(history, amount: 1000), ['Zeta', 'Alpha']);
      },
    );

    test('everything else equal the most recent comes first', () {
      final history = [
        _tx('Alpha', DateTime(2026, 11, 24)),
        _tx('Zeta', DateTime(2026, 11, 25)),
      ];
      expect(_suggest(history, amount: 1000), ['Zeta', 'Alpha']);
    });

    test('a recent label beats an old one used more often', () {
      final history = [
        _tx('Ancien', DateTime(2025, 1, 8)),
        _tx('Ancien', DateTime(2025, 1, 15)),
        _tx('Ancien', DateTime(2025, 1, 22)),
        _tx('Recent', DateTime(2026, 11, 18)),
      ];
      expect(_suggest(history, amount: 1000), ['Recent', 'Ancien']);
    });
  });

  group('candidates', () {
    final valid = _tx('Valide', DateTime(2026, 11, 18));

    test('the baseline is suggested', () {
      expect(_suggest([valid]), ['Valide']);
    });

    test('an entry dated the day of the entry is a candidate', () {
      expect(_suggest([_tx('Aujourdhui', _today)]), ['Aujourdhui']);
    });

    test('another category is excluded', () {
      final other = _tx('Autre', DateTime(2026, 11, 18), category: 'cat-fun');
      expect(_suggest([valid, other]), ['Valide']);
    });

    test('a transfer movement is excluded', () {
      final transfer = _tx(
        'Virement',
        DateTime(2026, 11, 18),
        transferId: 'trf-1',
      );
      expect(_suggest([valid, transfer]), ['Valide']);
    });

    test('a bank entry is excluded', () {
      final bank = _tx(
        'CB RESTO 1234',
        DateTime(2026, 11, 18),
        source: TransactionSource.bank,
      );
      expect(_suggest([valid, bank]), ['Valide']);
    });

    test('a matched or imported entry stays a candidate', () {
      final matched = _tx(
        'Rapproche',
        DateTime(2026, 11, 18),
        source: TransactionSource.matched,
      );
      final imported = _tx(
        'Importe',
        DateTime(2026, 11, 18),
        source: TransactionSource.imported,
      );
      expect(
        _suggest([matched, imported]),
        unorderedEquals(['Rapproche', 'Importe']),
      );
    });

    test('a label equal to the category name (any case) is excluded', () {
      final named = _tx('restaurants', DateTime(2026, 11, 18));
      expect(_suggest([valid, named]), ['Valide']);
    });

    test('an empty label is excluded', () {
      expect(_suggest([valid, _tx('', DateTime(2026, 11, 18))]), ['Valide']);
    });

    test('an entry older than 730 days is excluded', () {
      final old = _tx('Vieux', DateTime(2024, 6, 1));
      expect(_suggest([valid, old]), ['Valide']);
    });

    test('an entry dated after the day of the entry is excluded', () {
      final future = _tx('Futur', DateTime(2026, 11, 28));
      expect(_suggest([valid, future]), ['Valide']);
    });

    test('the entry being edited is excluded', () {
      final edited = _tx('Edite', DateTime(2026, 11, 18), id: 'tx-edited');
      expect(_suggest([valid, edited], editingId: 'tx-edited'), ['Valide']);
      expect(_suggest([valid, edited]), unorderedEquals(['Valide', 'Edite']));
    });

    test('no history gives no suggestion', () {
      expect(_suggest([]), isEmpty);
    });
  });

  group('grouping', () {
    test('case and repeated spaces make one label, shown as the latest', () {
      final history = [
        _tx('pizza  nonna', DateTime(2026, 11, 10)),
        _tx('PIZZA NONNA', DateTime(2026, 11, 12)),
        _tx('Pizza Nonna', DateTime(2026, 11, 18)),
      ];
      expect(_suggest(history), ['Pizza Nonna']);
    });

    test('the spelling of the most recent occurrence wins', () {
      final history = [
        _tx('Pizza Nonna', DateTime(2026, 11, 10)),
        _tx('pizza nonna', DateTime(2026, 11, 18)),
      ];
      expect(_suggest(history), ['pizza nonna']);
    });

    test('accents count: Café and Cafe are two labels', () {
      final history = [
        _tx('Café', DateTime(2026, 11, 18)),
        _tx('Cafe', DateTime(2026, 11, 18)),
      ];
      expect(_suggest(history), unorderedEquals(['Café', 'Cafe']));
    });
  });

  group('limit and text filter', () {
    test('at most 4 labels, the best ones', () {
      final history = <Transaction>[];
      // L1 six times ... L6 once, on Monday to Thursday of the last week.
      for (var label = 1; label <= 6; label++) {
        for (var n = 0; n < 7 - label; n++) {
          history.add(_tx('L$label', DateTime(2026, 11, 23 + n % 4)));
        }
      }
      expect(_suggest(history), ['L1', 'L2', 'L3', 'L4']);
    });

    test('"pi" keeps only Pizza Nonna', () {
      expect(_suggest(_lunchHistory(), text: 'pi'), ['Pizza Nonna']);
    });

    test('the filter ignores case and accents', () {
      expect(_suggest(_lunchHistory(), text: 'PIZZA'), ['Pizza Nonna']);
      expect(_suggest(_lunchHistory(), text: 'pïzza'), ['Pizza Nonna']);
    });

    test('the filter looks inside the label, not only at its start', () {
      expect(_suggest(_lunchHistory(), text: 'nonn'), ['Pizza Nonna']);
    });

    test('a text without match gives an empty list', () {
      expect(_suggest(_lunchHistory(), text: 'xyz'), isEmpty);
    });

    test('a text equal to a suggestion does not filter', () {
      expect(_suggest(_lunchHistory(), text: 'pizza nonna', amount: 900), [
        'Cantine',
        'Pizza Nonna',
      ]);
    });

    test('the filter applies before the limit of 4', () {
      final history = [
        for (var i = 0; i < 6; i++)
          for (var n = 0; n < 6 - i; n++)
            _tx('Plat $i', DateTime(2026, 11, 23 + n % 4)),
        _tx('Soupe', DateTime(2026, 11, 20)),
      ];
      expect(_suggest(history, text: 'sou'), ['Soupe']);
    });
  });
}
