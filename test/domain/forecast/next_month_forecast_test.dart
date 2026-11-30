import 'package:budget/domain/forecast/next_month_forecast.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'December (31 days) from 27 Nov.: 10 EUR a day x 31 x 1.2 = 372 EUR',
    () {
      expect(
        nextMonthForecast(
          today: DateTime(2026, 11, 27),
          variableDailyAverage: const Money(1000),
          seasonalCoefficient: 1.2,
        ),
        const Money(37200),
      );
    },
  );

  test('a neutral coefficient (1.0) is the daily average x the days', () {
    expect(
      nextMonthForecast(
        today: DateTime(2026, 11, 27),
        variableDailyAverage: const Money(1000),
        seasonalCoefficient: 1,
      ),
      const Money(31000),
    );
  });

  test('February has 28 days in 2027 (from January)', () {
    expect(
      nextMonthForecast(
        today: DateTime(2027, 1, 15),
        variableDailyAverage: const Money(1000),
        seasonalCoefficient: 1,
      ),
      const Money(28000),
    );
  });

  test('December of one year to January of the next: 31 days', () {
    expect(
      nextMonthForecast(
        today: DateTime(2026, 12, 31),
        variableDailyAverage: const Money(1000),
        seasonalCoefficient: 1,
      ),
      const Money(31000),
    );
  });

  test('the result is rounded to the cent', () {
    expect(
      nextMonthForecast(
        today: DateTime(2026, 11, 27),
        variableDailyAverage: const Money(333),
        seasonalCoefficient: 1.15,
      ),
      // 333 x 31 x 1.15 = 11 871.45 cents
      const Money(11871),
    );
  });
}
