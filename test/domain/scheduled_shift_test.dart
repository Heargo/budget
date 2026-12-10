import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/forecast/balance_forecast.dart';
import 'package:budget/domain/forecast/month_forecast.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/operations/upcoming_count.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:budget/domain/recurrence/shift.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 11, 27);

const account = Account(
  id: 'a',
  name: 'Compte courant',
  shortName: 'Courant',
  number: '4821',
  kind: AccountKind.current,
  colorRef: ColorRef.palette(0),
  openingBalance: Money(0),
);

/// Loyer: monthly from 2 Dec 2026, -890 EUR.
ScheduledPayment rent({
  Recurrence? recurrence,
  DateTime? materializedThrough,
  ({DateTime from, DateTime to})? shift,
  bool active = true,
}) => ScheduledPayment(
  id: 'sp-04',
  accountId: 'a',
  amount: const Money(-89000),
  label: 'Loyer',
  kind: ScheduledPaymentKind.bill,
  recurrence:
      recurrence ??
      RecurrencePreset.monthly.toRecurrence(start: DateTime(2026, 12, 2)),
  materializedThrough: materializedThrough,
  shift: shift,
  active: active,
);

({DateTime from, DateTime to}) shifted(DateTime from, DateTime to) =>
    (from: from, to: to);

ScheduledPayment apply(
  ScheduledPayment p,
  DateTime to,
  ShiftScope scope, {
  DateTime? now,
}) => shiftScheduledPayment(p, to: to, scope: scope, today: now ?? today);

List<DateTime?> nextDates(ScheduledPayment p, int n) {
  final r = p.recurrence;
  final done = p.materializedThrough;
  final result = <DateTime?>[];
  for (var k = 0; result.length < n; k++) {
    final d = r.occurrence(k);
    if (d == null) {
      result.add(null);
      continue;
    }
    if (done == null || d.isAfter(done)) result.add(d);
  }
  return result;
}

void main() {
  group('nextDue', () {
    test('a shift makes the next due date the new date', () {
      final p = rent(
        shift: shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 9)),
      );

      expect(p.nextDue, DateTime(2026, 12, 9));
    });

    test('without shift the next due date is unchanged', () {
      expect(rent().nextDue, DateTime(2026, 12, 2));
    });

    test('copyWith keeps the shift, replaces it, and clears it', () {
      final p = rent(
        shift: shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 9)),
      );

      expect(p.copyWith(active: false).shift, p.shift);
      expect(
        p
            .copyWith(
              shift: shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 12)),
            )
            .shift,
        shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 12)),
      );
      expect(p.copyWith(clearShift: true).shift, isNull);
    });
  });

  group('shift "one"', () {
    test('9 Dec sets the shift (2 Dec -> 9 Dec) and leaves the recurrence', () {
      final p = apply(rent(), DateTime(2026, 12, 9), ShiftScope.one);

      expect(p.shift, shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 9)));
      expect(p.nextDue, DateTime(2026, 12, 9));
      expect(p.recurrence.start, DateTime(2026, 12, 2));
      expect(p.recurrence.occurrence(1), DateTime(2027, 1, 2));
    });

    test('shifting again 9 -> 12 Dec keeps the original date 2 Dec', () {
      final first = apply(rent(), DateTime(2026, 12, 9), ShiftScope.one);

      final again = apply(first, DateTime(2026, 12, 12), ShiftScope.one);

      expect(
        again.shift,
        shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 12)),
      );
    });

    test('going back to 2 Dec clears the shift', () {
      final first = apply(rent(), DateTime(2026, 12, 9), ShiftScope.one);

      final back = apply(first, DateTime(2026, 12, 2), ShiftScope.one);

      expect(back.shift, isNull);
      expect(back.nextDue, DateTime(2026, 12, 2));
    });

    test('1 Jan 2027, the eve of the next original due date, is accepted', () {
      final p = apply(rent(), DateTime(2027, 1, 1), ShiftScope.one);

      expect(p.nextDue, DateTime(2027, 1, 1));
    });

    test('2 Jan 2027 and later are refused: it would double the next one', () {
      expect(
        () => apply(rent(), DateTime(2027, 1, 2), ShiftScope.one),
        throwsA(isA<BudgetError>()),
      );
      expect(
        () => apply(rent(), DateTime(2027, 1, 5), ShiftScope.one),
        throwsA(isA<BudgetError>()),
      );
    });

    test('today (27 Nov) and the past are refused, tomorrow is accepted', () {
      expect(
        () => apply(rent(), DateTime(2026, 11, 27), ShiftScope.one),
        throwsA(isA<BudgetError>()),
      );
      expect(
        () => apply(rent(), DateTime(2026, 11, 26), ShiftScope.one),
        throwsA(isA<BudgetError>()),
      );
      expect(
        apply(rent(), DateTime(2026, 11, 28), ShiftScope.one).nextDue,
        DateTime(2026, 11, 28),
      );
    });
  });

  group('shift "series"', () {
    test('9 Dec: next dates are 9 Dec, 9 Jan, 9 Feb and no shift is kept', () {
      final withShift = rent(
        shift: shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 5)),
      );

      final p = apply(withShift, DateTime(2026, 12, 9), ShiftScope.series);

      expect(p.shift, isNull);
      expect(p.recurrence.start, DateTime(2026, 12, 9));
      expect(nextDates(p, 3), [
        DateTime(2026, 12, 9),
        DateTime(2027, 1, 9),
        DateTime(2027, 2, 9),
      ]);
      expect(p.nextDue, DateTime(2026, 12, 9));
    });

    test('materializedThrough is left as it was', () {
      final p = apply(
        rent(materializedThrough: DateTime(2026, 11, 26)),
        DateTime(2026, 12, 9),
        ShiftScope.series,
      );

      expect(p.materializedThrough, DateTime(2026, 11, 26));
    });

    test('"after 6 times" with 2 passed: 4 occurrences remain from the new '
        'date', () {
      final p = rent(
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 9, 2),
          end: const RecurrenceEnd.count(6),
        ),
        materializedThrough: DateTime(2026, 10, 2),
      );

      final shiftedP = apply(
        p,
        DateTime(2026, 11, 9),
        ShiftScope.series,
        now: DateTime(2026, 10, 27),
      );

      expect(nextDates(shiftedP, 5), [
        DateTime(2026, 11, 9),
        DateTime(2026, 12, 9),
        DateTime(2027, 1, 9),
        DateTime(2027, 2, 9),
        null,
      ]);
    });

    test('an end date is unchanged, and a date after it is refused', () {
      final p = rent(
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 12, 2),
          end: RecurrenceEnd.until(DateTime(2027, 3, 1)),
        ),
      );

      final ok = apply(p, DateTime(2027, 3, 1), ShiftScope.series);

      expect(ok.recurrence.end, RecurrenceEnd.until(DateTime(2027, 3, 1)));
      expect(
        () => apply(p, DateTime(2027, 3, 2), ShiftScope.series),
        throwsA(isA<BudgetError>()),
      );
    });

    test('31 Dec on a monthly: the February due date is 28 Feb 2027', () {
      final p = apply(rent(), DateTime(2026, 12, 31), ShiftScope.series);

      expect(nextDates(p, 3), [
        DateTime(2026, 12, 31),
        DateTime(2027, 1, 31),
        DateTime(2027, 2, 28),
      ]);
    });

    test('the latest date is 31 Dec of next year', () {
      expect(
        apply(rent(), DateTime(2027, 12, 31), ShiftScope.series).nextDue,
        DateTime(2027, 12, 31),
      );
      expect(
        () => apply(rent(), DateTime(2028, 1, 1), ShiftScope.series),
        throwsA(isA<BudgetError>()),
      );
    });

    test('today and the past are refused', () {
      expect(
        () => apply(rent(), DateTime(2026, 11, 27), ShiftScope.series),
        throwsA(isA<BudgetError>()),
      );
    });
  });

  group('one-off payment', () {
    ScheduledPayment once() => rent(
      recurrence: RecurrencePreset.once.toRecurrence(
        start: DateTime(2026, 12, 5),
      ),
    );

    test('the new date becomes its start and due date, without shift', () {
      final p = apply(once(), DateTime(2026, 12, 20), ShiftScope.series);

      expect(p.recurrence.start, DateTime(2026, 12, 20));
      expect(p.recurrence.end, const RecurrenceEnd.count(1));
      expect(p.nextDue, DateTime(2026, 12, 20));
      expect(p.shift, isNull);
    });

    test('same bounds: tomorrow to 31 Dec of next year', () {
      expect(
        apply(once(), DateTime(2027, 12, 31), ShiftScope.series).nextDue,
        DateTime(2027, 12, 31),
      );
      expect(
        () => apply(once(), DateTime(2028, 1, 1), ShiftScope.series),
        throwsA(isA<BudgetError>()),
      );
      expect(
        () => apply(once(), DateTime(2026, 11, 27), ShiftScope.series),
        throwsA(isA<BudgetError>()),
      );
    });
  });

  group('forecasts count the shifted date only', () {
    final shiftedRent = rent(
      shift: shifted(DateTime(2026, 12, 2), DateTime(2026, 12, 9)),
    );

    test('balance forecast: one -890 EUR event on 9 Dec, none on 2 Dec', () {
      final f = forecastBalance(
        account: account,
        balance: const Money(500000),
        today: today,
        scheduled: [shiftedRent],
        habits: const [],
        dailyVariable: const Money(0),
        coefficients: List<double>.filled(12, 1),
        includeVariable: false,
      );

      expect(f.events.map((e) => e.date), [DateTime(2026, 12, 9)]);
      expect(f.events.single.amount, const Money(-89000));
    });

    test('month forecast on 1 Dec counts the bill once (9 Dec)', () {
      final f = forecastMonth(
        today: DateTime(2026, 12, 1),
        transactions: const [],
        scheduled: [shiftedRent],
        accountFilter: const AccountFilter.account('a'),
      );

      expect(f.remainingScheduled, const Money(89000));
    });

    test('month forecast: a bill shifted out of the month leaves it', () {
      final p = rent(
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 12, 28),
        ),
        shift: shifted(DateTime(2026, 12, 28), DateTime(2027, 1, 2)),
      );

      final f = forecastMonth(
        today: DateTime(2026, 12, 1),
        transactions: const [],
        scheduled: [p],
        accountFilter: const AccountFilter.account('a'),
      );

      expect(f.remainingScheduled, const Money(0));
    });

    test('a paused payment ignores its shift', () {
      final paused = shiftedRent.copyWith(active: false);

      final f = forecastBalance(
        account: account,
        balance: const Money(500000),
        today: today,
        scheduled: [paused],
        habits: const [],
        dailyVariable: const Money(0),
        coefficients: List<double>.filled(12, 1),
        includeVariable: false,
      );

      expect(f.events, isEmpty);
    });

    test('upcoming count: a bill due today (28 Nov) shifted to 5 Dec still '
        'counts as upcoming', () {
      final due = rent(
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 11, 28),
        ),
      );
      final moved = due.copyWith(
        shift: shifted(DateTime(2026, 11, 28), DateTime(2026, 12, 5)),
      );
      int count(ScheduledPayment p) => upcomingOperationsCount(
        payments: [p],
        filter: const AccountFilter.all(),
        today: DateTime(2026, 11, 28),
      );

      expect(count(due), 0);
      expect(count(moved), 1);
    });
  });
}
