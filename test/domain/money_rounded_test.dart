import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/nice_ticks.dart';
import 'package:flutter_test/flutter_test.dart';

// fr grouping separator is U+202F, the space before the euro sign is U+00A0.
void main() {
  group('Money.formatRounded', () {
    test('rounds to the euro in French', () {
      expect(const Money(123456).formatRounded('fr'), '1 235 €');
    });

    test('rounds to the euro in English', () {
      expect(const Money(123456).formatRounded('en'), '€1,235');
    });

    test('rounds half up: 1 239,50 € gives 1 240 €', () {
      expect(const Money(123950).formatRounded('fr'), '1 240 €');
    });

    test('rounds just below the half down', () {
      expect(const Money(123949).formatRounded('fr'), '1 239 €');
    });

    test('zero is 0 €', () {
      expect(const Money(0).formatRounded('fr'), '0 €');
      expect(const Money(0).formatRounded('en'), '€0');
    });
  });

  group('niceTicks', () {
    test('1 840 € in 3 ticks: 0, 1 000, 2 000', () {
      expect(niceTicks(const Money(184000), 3), [
        const Money(0),
        const Money(100000),
        const Money(200000),
      ]);
    });

    test('ticks start at 0, are evenly spaced, round and cover the max', () {
      final ticks = niceTicks(const Money(245000), 3);
      expect(ticks, hasLength(3));
      expect(ticks.first, const Money(0));
      expect(ticks.last.cents, greaterThanOrEqualTo(245000));
      expect(ticks[1].cents - ticks[0].cents, ticks[2].cents - ticks[1].cents);
      for (final t in ticks) {
        expect(t.cents % 50000, 0, reason: '$t is a multiple of 500 EUR');
      }
    });
  });
}
