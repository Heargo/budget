import 'package:budget/domain/recurrence/describe.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Recurrence monthly(DateTime start, {RecurrenceEnd? end}) => Recurrence(
    start: start,
    interval: const Interval(1, IntervalUnit.month),
    end: end ?? const RecurrenceEnd.never(),
  );

  List<DateTime> first(Recurrence r, int n) => [
    for (var k = 0; k < n; k++) r.occurrence(k)!,
  ];

  group('month arithmetic', () {
    test('keeps the original day, clamped to the end of the month', () {
      final r = monthly(DateTime(2027, 1, 31));
      expect(first(r, 4), [
        DateTime(2027, 1, 31),
        DateTime(2027, 2, 28),
        DateTime(2027, 3, 31),
        DateTime(2027, 4, 30),
      ]);
    });

    test('February of a leap year has 29 days', () {
      final r = monthly(DateTime(2028, 1, 31));
      expect(first(r, 3), [
        DateTime(2028, 1, 31),
        DateTime(2028, 2, 29),
        DateTime(2028, 3, 31),
      ]);
    });

    test('is computed from the start, so a short month does not drift', () {
      final r = monthly(DateTime(2027, 1, 30));
      expect(r.occurrence(2), DateTime(2027, 3, 30));
      expect(r.occurrence(12), DateTime(2028, 1, 30));
    });
  });

  group('intervals', () {
    test('every 10 days with count(3), and last', () {
      final r = Recurrence(
        start: DateTime(2026, 11, 27),
        interval: const Interval(10, IntervalUnit.day),
        end: const RecurrenceEnd.count(3),
      );
      expect(
        r.occurrences(from: DateTime(2026, 1, 1), to: DateTime(2027, 1, 1)),
        [DateTime(2026, 11, 27), DateTime(2026, 12, 7), DateTime(2026, 12, 17)],
      );
      expect(r.last, DateTime(2026, 12, 17));
    });

    test('weekly steps by 7 days', () {
      final r = Recurrence(
        start: DateTime(2026, 12, 3),
        interval: const Interval(1, IntervalUnit.week),
        end: const RecurrenceEnd.never(),
      );
      expect(first(r, 3), [
        DateTime(2026, 12, 3),
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 17),
      ]);
    });

    test('every 2 months', () {
      final r = Recurrence(
        start: DateTime(2026, 11, 5),
        interval: const Interval(2, IntervalUnit.month),
        end: const RecurrenceEnd.never(),
      );
      expect(first(r, 3), [
        DateTime(2026, 11, 5),
        DateTime(2027, 1, 5),
        DateTime(2027, 3, 5),
      ]);
    });

    test('interval n and count n must be at least 1', () {
      expect(
        () => Interval(0, IntervalUnit.day),
        throwsA(isA<AssertionError>()),
      );
      expect(() => RecurrenceEnd.count(0), throwsA(isA<AssertionError>()));
    });
  });

  group('end', () {
    test('until is inclusive: 13 monthly occurrences over a year', () {
      final r = monthly(
        DateTime(2026, 11, 27),
        end: RecurrenceEnd.until(DateTime(2027, 11, 27)),
      );
      final all = r.occurrences(
        from: DateTime(2026, 1, 1),
        to: DateTime(2030, 1, 1),
      );
      expect(all.length, 13);
      expect(all.first, DateTime(2026, 11, 27));
      expect(all.last, DateTime(2027, 11, 27));
      expect(r.last, DateTime(2027, 11, 27));
    });

    test('until the day before drops the last occurrence', () {
      final r = monthly(
        DateTime(2026, 11, 27),
        end: RecurrenceEnd.until(DateTime(2027, 11, 26)),
      );
      expect(
        r
            .occurrences(from: DateTime(2026, 1, 1), to: DateTime(2030, 1, 1))
            .length,
        12,
      );
      expect(r.last, DateTime(2027, 10, 27));
    });

    test('count(12) monthly ends on 27 Oct 2027', () {
      final r = monthly(
        DateTime(2026, 11, 27),
        end: const RecurrenceEnd.count(12),
      );
      expect(r.last, DateTime(2027, 10, 27));
      expect(r.occurrence(11), DateTime(2027, 10, 27));
      expect(r.occurrence(12), isNull);
    });

    test('last is null without end', () {
      expect(monthly(DateTime(2026, 11, 27)).last, isNull);
    });

    test('occurrence(k) is null after an until end', () {
      final r = monthly(
        DateTime(2026, 11, 27),
        end: RecurrenceEnd.until(DateTime(2027, 1, 27)),
      );
      expect(r.occurrence(2), DateTime(2027, 1, 27));
      expect(r.occurrence(3), isNull);
    });
  });

  group('occurrences(from, to)', () {
    final r = Recurrence(
      start: DateTime(2026, 11, 27),
      interval: const Interval(10, IntervalUnit.day),
      end: const RecurrenceEnd.count(3),
    );

    test('from is inclusive, to is exclusive', () {
      expect(
        r.occurrences(from: DateTime(2026, 12, 7), to: DateTime(2026, 12, 17)),
        [DateTime(2026, 12, 7)],
      );
    });

    test('count is respected when the window starts after the start', () {
      expect(
        r.occurrences(from: DateTime(2026, 12, 5), to: DateTime(2027, 6, 1)),
        [DateTime(2026, 12, 7), DateTime(2026, 12, 17)],
      );
      expect(
        r.occurrences(from: DateTime(2026, 12, 10), to: DateTime(2027, 6, 1)),
        [DateTime(2026, 12, 17)],
      );
    });

    test('a window after the end or before the start is empty', () {
      expect(
        r.occurrences(from: DateTime(2027, 1, 1), to: DateTime(2027, 6, 1)),
        isEmpty,
      );
      expect(
        r.occurrences(from: DateTime(2026, 1, 1), to: DateTime(2026, 11, 27)),
        isEmpty,
      );
    });

    test('an infinite recurrence only returns the requested window', () {
      final inf = monthly(DateTime(2026, 11, 27));
      expect(
        inf.occurrences(from: DateTime(2027, 3, 1), to: DateTime(2027, 6, 1)),
        [DateTime(2027, 3, 27), DateTime(2027, 4, 27), DateTime(2027, 5, 27)],
      );
    });
  });

  group('RecurrencePreset', () {
    final start = DateTime(2026, 11, 27);
    List<DateTime> firstOf(RecurrencePreset p, int n) =>
        first(p.toRecurrence(start: start), n);

    test('once yields a single occurrence', () {
      final r = RecurrencePreset.once.toRecurrence(start: start);
      expect(
        r.occurrences(from: DateTime(2026, 1, 1), to: DateTime(2030, 1, 1)),
        [start],
      );
      expect(r.last, start);
    });

    test('biweekly is every 14 days', () {
      expect(firstOf(RecurrencePreset.biweekly, 3), [
        DateTime(2026, 11, 27),
        DateTime(2026, 12, 11),
        DateTime(2026, 12, 25),
      ]);
    });

    test('weekly is every 7 days', () {
      expect(firstOf(RecurrencePreset.weekly, 2), [
        DateTime(2026, 11, 27),
        DateTime(2026, 12, 4),
      ]);
    });

    test('monthly, quarterly, semiannual, yearly', () {
      expect(firstOf(RecurrencePreset.monthly, 2).last, DateTime(2026, 12, 27));
      expect(firstOf(RecurrencePreset.quarterly, 3), [
        DateTime(2026, 11, 27),
        DateTime(2027, 2, 27),
        DateTime(2027, 5, 27),
      ]);
      expect(
        firstOf(RecurrencePreset.semiannual, 2).last,
        DateTime(2027, 5, 27),
      );
      expect(firstOf(RecurrencePreset.yearly, 2).last, DateTime(2027, 11, 27));
    });

    test('quarterly keeps the end-of-month clamping', () {
      final r = RecurrencePreset.quarterly.toRecurrence(
        start: DateTime(2026, 11, 30),
      );
      expect(first(r, 3), [
        DateTime(2026, 11, 30),
        DateTime(2027, 2, 28),
        DateTime(2027, 5, 30),
      ]);
    });

    test('custom(n, unit)', () {
      final p = RecurrencePreset.custom(3, IntervalUnit.week);
      expect(firstOf(p, 3), [
        DateTime(2026, 11, 27),
        DateTime(2026, 12, 18),
        DateTime(2027, 1, 8),
      ]);
    });

    test('toRecurrence accepts an end', () {
      final r = RecurrencePreset.monthly.toRecurrence(
        start: start,
        end: const RecurrenceEnd.count(12),
      );
      expect(r.last, DateTime(2027, 10, 27));
    });
  });

  group('describe', () {
    final today = DateTime(2026, 11, 27);

    test('monthly for 12 times: preset, end, next occurrences, last', () {
      final d = describe(
        monthly(DateTime(2026, 11, 27), end: const RecurrenceEnd.count(12)),
        today: today,
      );
      expect(d.preset, RecurrencePreset.monthly);
      expect(d.interval, const Interval(1, IntervalUnit.month));
      expect(d.end, const RecurrenceEnd.count(12));
      expect(d.nextOccurrences.first, DateTime(2026, 11, 27));
      expect(d.last, DateTime(2027, 10, 27));
    });

    test('nextOccurrences starts at today (inclusive), 3 by default', () {
      final d = describe(monthly(DateTime(2026, 1, 15)), today: today);
      expect(d.nextOccurrences, [
        DateTime(2026, 12, 15),
        DateTime(2027, 1, 15),
        DateTime(2027, 2, 15),
      ]);
      expect(d.last, isNull);
    });

    test('nextOccurrences is capped by the end', () {
      final d = describe(
        monthly(DateTime(2026, 1, 15), end: const RecurrenceEnd.count(12)),
        today: today,
      );
      expect(d.nextOccurrences, [DateTime(2026, 12, 15)]);
    });

    test('nextOccurrences is empty once finished', () {
      final d = describe(
        monthly(DateTime(2026, 1, 15), end: const RecurrenceEnd.count(3)),
        today: today,
      );
      expect(d.nextOccurrences, isEmpty);
      expect(d.last, DateTime(2026, 3, 15));
    });

    test('nextCount limits the number of upcoming occurrences', () {
      final d = describe(
        monthly(DateTime(2026, 1, 15)),
        today: today,
        nextCount: 1,
      );
      expect(d.nextOccurrences, [DateTime(2026, 12, 15)]);
    });

    test('recognises every shortcut, custom otherwise', () {
      RecurrencePreset presetOf(int n, IntervalUnit u) => describe(
        Recurrence(
          start: DateTime(2026, 1, 1),
          interval: Interval(n, u),
          end: const RecurrenceEnd.never(),
        ),
        today: today,
      ).preset;
      expect(presetOf(1, IntervalUnit.week), RecurrencePreset.weekly);
      expect(presetOf(2, IntervalUnit.week), RecurrencePreset.biweekly);
      expect(presetOf(1, IntervalUnit.month), RecurrencePreset.monthly);
      expect(presetOf(3, IntervalUnit.month), RecurrencePreset.quarterly);
      expect(presetOf(6, IntervalUnit.month), RecurrencePreset.semiannual);
      expect(presetOf(12, IntervalUnit.month), RecurrencePreset.yearly);
      expect(
        presetOf(10, IntervalUnit.day),
        RecurrencePreset.custom(10, IntervalUnit.day),
      );
      expect(
        presetOf(2, IntervalUnit.month),
        RecurrencePreset.custom(2, IntervalUnit.month),
      );
    });

    test('a single occurrence is described as once', () {
      final d = describe(
        RecurrencePreset.once.toRecurrence(start: DateTime(2026, 12, 24)),
        today: today,
      );
      expect(d.preset, RecurrencePreset.once);
      expect(d.nextOccurrences, [DateTime(2026, 12, 24)]);
      expect(d.last, DateTime(2026, 12, 24));
    });
  });

  group('value equality', () {
    test('Interval and RecurrenceEnd compare by value', () {
      expect(
        const Interval(2, IntervalUnit.week),
        const Interval(2, IntervalUnit.week),
      );
      expect(const RecurrenceEnd.count(3), const RecurrenceEnd.count(3));
      expect(
        RecurrenceEnd.until(DateTime(2027, 1, 1)),
        RecurrenceEnd.until(DateTime(2027, 1, 1)),
      );
      expect(const RecurrenceEnd.count(3), isNot(const RecurrenceEnd.count(4)));
      expect(const RecurrenceEnd.never(), isNot(const RecurrenceEnd.count(1)));
    });
  });
}
