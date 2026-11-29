import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/axis_ticks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a step of 1 000 € for a 2 250 € span, strictly inside the bounds', () {
    expect(axisTicks(const Money(209442), const Money(434442)), const [
      Money(300000),
      Money(400000),
    ]);
  });

  test('negative bounds include the 0 tick', () {
    expect(axisTicks(const Money(-40558), const Money(184442)), const [
      Money(0),
      Money(100000),
    ]);
  });

  test('a flat curve has no tick', () {
    expect(axisTicks(const Money(1000), const Money(1000)), isEmpty);
  });
}
