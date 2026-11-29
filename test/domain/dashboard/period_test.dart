import 'package:budget/domain/dashboard/period.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-11-27 is a Friday; 2026-11-23 a Monday.
  final today = DateTime(2026, 11, 27, 10);

  group('Period.containing', () {
    test('a day starts at midnight', () {
      final p = Period.containing(PeriodUnit.day, DateTime(2026, 11, 27, 15));
      expect(p.start, DateTime(2026, 11, 27));
    });

    test('a week starts on the Monday, Sunday included', () {
      expect(
        Period.containing(PeriodUnit.week, DateTime(2026, 11, 27)).start,
        DateTime(2026, 11, 23),
      );
      expect(
        Period.containing(PeriodUnit.week, DateTime(2026, 11, 29)).start,
        DateTime(2026, 11, 23),
      );
      expect(
        Period.containing(PeriodUnit.week, DateTime(2026, 11, 30)).start,
        DateTime(2026, 11, 30),
      );
    });

    test('a month and a year start on their first day', () {
      expect(
        Period.containing(PeriodUnit.month, DateTime(2026, 11, 27)).start,
        DateTime(2026, 11),
      );
      expect(
        Period.containing(PeriodUnit.year, DateTime(2026, 11, 27)).start,
        DateTime(2026),
      );
    });

    test('periods with the same unit and start are equal', () {
      expect(
        Period.containing(PeriodUnit.week, DateTime(2026, 11, 25)),
        Period.containing(PeriodUnit.week, DateTime(2026, 11, 29)),
      );
    });
  });

  group('contains', () {
    test('day', () {
      final p = Period(PeriodUnit.day, DateTime(2026, 11, 27));
      expect(p.contains(DateTime(2026, 11, 27, 23, 59)), isTrue);
      expect(p.contains(DateTime(2026, 11, 26, 23, 59)), isFalse);
      expect(p.contains(DateTime(2026, 11, 28)), isFalse);
    });

    test('week, Monday to Sunday', () {
      final p = Period(PeriodUnit.week, DateTime(2026, 11, 23));
      expect(p.contains(DateTime(2026, 11, 22)), isFalse);
      expect(p.contains(DateTime(2026, 11, 23)), isTrue);
      expect(p.contains(DateTime(2026, 11, 29, 20)), isTrue);
      expect(p.contains(DateTime(2026, 11, 30)), isFalse);
    });

    test('month and year', () {
      final month = Period(PeriodUnit.month, DateTime(2026, 11));
      expect(month.contains(DateTime(2026, 10, 31)), isFalse);
      expect(month.contains(DateTime(2026, 11, 30)), isTrue);
      expect(month.contains(DateTime(2026, 12)), isFalse);
      final year = Period(PeriodUnit.year, DateTime(2026));
      expect(year.contains(DateTime(2025, 12, 31)), isFalse);
      expect(year.contains(DateTime(2026, 12, 31)), isTrue);
      expect(year.contains(DateTime(2027)), isFalse);
    });
  });

  group('next and previous', () {
    test('day, week, month, year', () {
      expect(
        Period(PeriodUnit.day, DateTime(2026, 11, 30)).next,
        Period(PeriodUnit.day, DateTime(2026, 12)),
      );
      expect(
        Period(PeriodUnit.week, DateTime(2026, 11, 23)).next,
        Period(PeriodUnit.week, DateTime(2026, 11, 30)),
      );
      expect(
        Period(PeriodUnit.week, DateTime(2026, 11, 23)).previous,
        Period(PeriodUnit.week, DateTime(2026, 11, 16)),
      );
      expect(
        Period(PeriodUnit.month, DateTime(2026, 12)).next,
        Period(PeriodUnit.month, DateTime(2027)),
      );
      expect(
        Period(PeriodUnit.month, DateTime(2026)).previous,
        Period(PeriodUnit.month, DateTime(2025, 12)),
      );
      expect(
        Period(PeriodUnit.year, DateTime(2026)).previous,
        Period(PeriodUnit.year, DateTime(2025)),
      );
    });
  });

  group('label', () {
    test('French', () {
      expect(
        Period(PeriodUnit.week, DateTime(2026, 11, 23)).label('fr'),
        '23–29 nov.',
      );
      expect(
        Period(PeriodUnit.month, DateTime(2026, 11)).label('fr'),
        'Novembre 2026',
      );
      expect(Period(PeriodUnit.year, DateTime(2026)).label('fr'), '2026');
    });
  });

  group('budgetFor, monthly budget 9 300,00 EUR', () {
    const monthly = Money(930000);

    test('a day: monthly budget / days of its month', () {
      // November has 30 days, December 31.
      expect(
        budgetFor(Period(PeriodUnit.day, DateTime(2026, 11, 27)), monthly),
        const Money(31000),
      );
      expect(
        budgetFor(Period(PeriodUnit.day, DateTime(2026, 12, 1)), monthly),
        const Money(30000),
      );
    });

    test('a week inside November: 7 x budget / 30', () {
      expect(
        budgetFor(Period(PeriodUnit.week, DateTime(2026, 11, 23)), monthly),
        const Money(217000),
      );
    });

    test('a week across November and December: 1 x /30 + 6 x /31', () {
      expect(
        budgetFor(Period(PeriodUnit.week, DateTime(2026, 11, 30)), monthly),
        const Money(211000),
      );
    });

    test('a week across October and November: 6 x /31 + 1 x /30', () {
      expect(
        budgetFor(Period(PeriodUnit.week, DateTime(2026, 10, 26)), monthly),
        const Money(211000),
      );
    });

    test('a month is the monthly budget, a year is 12 times it', () {
      expect(
        budgetFor(Period(PeriodUnit.month, DateTime(2026, 11)), monthly),
        monthly,
      );
      expect(
        budgetFor(Period(PeriodUnit.year, DateTime(2026)), monthly),
        const Money(11160000),
      );
    });
  });

  group('selectablePeriods', () {
    test('day: today and the 13 days before, newest first', () {
      final days = selectablePeriods(PeriodUnit.day, today);
      expect(days, hasLength(14));
      expect(days.first.start, DateTime(2026, 11, 27));
      expect(days.last.start, DateTime(2026, 11, 14));
    });

    test('week: the current week first, 8 weeks, none in the future', () {
      final weeks = selectablePeriods(PeriodUnit.week, today);
      expect(weeks, hasLength(8));
      expect(weeks.first.start, DateTime(2026, 11, 23));
      expect(weeks[1].start, DateTime(2026, 11, 16));
      expect(weeks.last.start, DateTime(2026, 10, 5));
    });

    test('month and year: from the first operation to now', () {
      final first = DateTime(2024, 1, 15);
      final months = selectablePeriods(
        PeriodUnit.month,
        today,
        firstOperation: first,
      );
      expect(months, hasLength(35));
      expect(months.first.start, DateTime(2026, 11));
      expect(months.last.start, DateTime(2024));

      final years = selectablePeriods(
        PeriodUnit.year,
        today,
        firstOperation: first,
      );
      expect(
        [for (final y in years) y.start],
        [DateTime(2026), DateTime(2025), DateTime(2024)],
      );
    });

    test('without operation, only the current month and year', () {
      expect(
        [for (final p in selectablePeriods(PeriodUnit.month, today)) p.start],
        [DateTime(2026, 11)],
      );
      expect(
        [for (final p in selectablePeriods(PeriodUnit.year, today)) p.start],
        [DateTime(2026)],
      );
    });
  });
}
