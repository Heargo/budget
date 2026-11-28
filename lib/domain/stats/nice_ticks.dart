import '../money.dart';

const _multipliers = [1, 1.5, 2, 3, 5];

/// [count] evenly spaced axis ticks from 0, with a round step (1, 1.5, 2, 3
/// or 5 times a power of ten euros), the last one at or above [max]:
/// `niceTicks(1 840 €, 3)` is 0, 1 000, 2 000.
List<Money> niceTicks(Money max, int count) {
  if (count < 2) return const [Money(0)];
  final needed = (max.cents + count - 2) ~/ (count - 1);
  var step = 100;
  for (var power = 100; step < needed; power *= 10) {
    for (final m in _multipliers) {
      step = (m * power).round();
      if (step >= needed) break;
    }
  }
  return [for (var i = 0; i < count; i++) Money(i * step)];
}
