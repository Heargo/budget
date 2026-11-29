import 'dart:math' as math;

import '../money.dart';

/// Round graduations for a value axis spanning [low] to [high]: a step of 1,
/// 2 or 5 times a power of ten giving about three intervals over the span,
/// and one tick at each multiple of the step strictly between the bounds.
/// `axisTicks(2 094 €, 4 344 €)` is 3 000 €, 4 000 €.
List<Money> axisTicks(Money low, Money high) {
  final span = high.cents - low.cents;
  if (span <= 0) return const [];
  final raw = span / 3;
  final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final f = raw / power;
  final step = math.max(
    1,
    ((f <= 1
                ? 1
                : f <= 2
                ? 2
                : f <= 5
                ? 5
                : 10) *
            power)
        .round(),
  );
  final ticks = <Money>[];
  // Floor division also holds for negative cents.
  var cents = (low.cents ~/ step) * step;
  if (cents <= low.cents) cents += step;
  for (; cents < high.cents; cents += step) {
    ticks.add(Money(cents));
  }
  return ticks;
}
