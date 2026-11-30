import '../money.dart';

/// Forecast of the month after the one of [today]: the variable daily average
/// over that month's days, times its seasonal coefficient.
Money nextMonthForecast({
  required DateTime today,
  required Money variableDailyAverage,
  required double seasonalCoefficient,
}) {
  final days = DateTime(today.year, today.month + 2, 0).day;
  return Money(
    (variableDailyAverage.cents * days * seasonalCoefficient).round(),
  );
}
