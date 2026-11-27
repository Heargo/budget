import 'package:budget/domain/forecast/annual_habits.dart';
import 'package:budget/domain/forecast/seasonality.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 11, 27);

Transaction tx(
  String id,
  DateTime date,
  int cents, {
  String? categoryId,
  String label = 'x',
  String? scheduledPaymentId,
}) => Transaction(
  id: id,
  accountId: 'a',
  date: date,
  amount: Money(cents),
  categoryId: categoryId,
  label: label,
  source: TransactionSource.manual,
  scheduledPaymentId: scheduledPaymentId,
);

/// 2024 and 2025: every month holds 1 000 EUR of expenses, except November
/// (1 060 EUR) and December (940 EUR): the monthly mean stays 1 000 EUR.
List<Transaction> twoYears() => [
  for (final year in [2024, 2025])
    for (var m = 1; m <= 12; m++)
      tx(
        '$year-$m',
        DateTime(year, m, 10),
        m == 11
            ? -106000
            : m == 12
            ? -94000
            : -100000,
      ),
];

List<Transaction> gifts({String? scheduledPaymentId}) => [
  tx(
    'g24',
    DateTime(2024, 12, 15),
    -38000,
    categoryId: 'cat-gifts',
    label: 'Cadeaux',
    scheduledPaymentId: scheduledPaymentId,
  ),
  tx(
    'g25',
    DateTime(2025, 12, 18),
    -45500,
    categoryId: 'cat-gifts',
    label: 'Cadeaux',
    scheduledPaymentId: scheduledPaymentId,
  ),
];

void main() {
  group('seasonalCoefficients', () {
    test('November at 1 060 EUR against a 1 000 EUR mean gives 1.06', () {
      final c = seasonalCoefficients(twoYears());
      expect(c, hasLength(12));
      expect(c[10], closeTo(1.06, 1e-9)); // index 0 = January
      expect(c[11], closeTo(0.94, 1e-9));
      expect(c[0], closeTo(1, 1e-9));
    });

    test('averages per-year ratios, a partial year included (ADR 0006)', () {
      final history = [
        // 2024, complete: 1 000 EUR every month, November included: ratio 1.
        for (var m = 1; m <= 12; m++) tx('a$m', DateTime(2024, m, 10), -100000),
        // 2025, partial: January 100 EUR, November 300 EUR. Its monthly mean
        // (over the months present) is 200 EUR: November ratio 1.5.
        tx('b1', DateTime(2025, 1, 10), -10000),
        tx('b11', DateTime(2025, 11, 10), -30000),
      ];
      // (1.0 + 1.5) / 2; a pooled mean of all months would give ~0.73.
      expect(seasonalCoefficients(history)[10], closeTo(1.25, 1e-9));
    });

    test('no history gives 1 for every month', () {
      expect(seasonalCoefficients(const []), everyElement(1));
      expect(seasonalCoefficients(const []), hasLength(12));
    });
  });

  group('detectAnnualHabits', () {
    test('same category around the same days two years in a row', () {
      final habits = detectAnnualHabits(gifts(), today);
      expect(habits, hasLength(1));
      final h = habits.single;
      expect(h.label, 'Cadeaux');
      expect(h.categoryId, 'cat-gifts');
      expect(h.window.month, 12);
      expect(h.estimate, const Money(41750));
      expect(h.occurrences, {
        2024: const Money(38000),
        2025: const Money(45500),
      });
    });

    test('a single year is not a habit', () {
      expect(detectAnnualHabits([gifts().first], today), isEmpty);
    });

    test('occurrences more than 15 days apart are not a habit', () {
      final far = [
        tx('a', DateTime(2024, 12, 1), -38000, categoryId: 'cat-gifts'),
        tx('b', DateTime(2025, 12, 28), -45500, categoryId: 'cat-gifts'),
      ];
      expect(detectAnnualHabits(far, today), isEmpty);
    });

    test('scheduled payments are excluded', () {
      expect(
        detectAnnualHabits(gifts(scheduledPaymentId: 'sp-1'), today),
        isEmpty,
      );
    });
  });
}
