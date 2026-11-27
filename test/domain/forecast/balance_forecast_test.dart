import 'package:budget/domain/forecast/balance_forecast.dart';
import 'package:budget/domain/forecast/month_forecast.dart'
    show AnnualHabitOccurrence;
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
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

final flat = List<double>.filled(12, 1);

ScheduledPayment payment(
  String id,
  DateTime start,
  int cents, {
  String accountId = 'a',
  RecurrencePreset preset = RecurrencePreset.once,
}) => ScheduledPayment(
  id: id,
  accountId: accountId,
  amount: Money(cents),
  label: id,
  kind: cents >= 0 ? ScheduledPaymentKind.income : ScheduledPaymentKind.bill,
  recurrence: preset.toRecurrence(start: start),
);

BalanceForecast run({
  List<ScheduledPayment> scheduled = const [],
  List<AnnualHabitOccurrence> habits = const [],
  int dailyVariable = 0,
  List<double>? coefficients,
  bool includeVariable = true,
}) => forecastBalance(
  account: account,
  balance: const Money(100000),
  today: today,
  scheduled: scheduled,
  habits: habits,
  dailyVariable: Money(dailyVariable),
  coefficients: coefficients ?? flat,
  includeVariable: includeVariable,
);

void main() {
  final byHand = [
    payment('salary', DateTime(2026, 12, 1), 200000),
    payment('rent', DateTime(2026, 12, 2), -90000),
  ];

  test('by hand: 1 000 EUR, +2 000 EUR on D+4, -900 EUR on D+5, 10 EUR/day: '
      'D+30 is 1 800 EUR and D+3 is 970 EUR', () {
    final f = run(scheduled: byHand, dailyVariable: 1000);

    expect(f.points[30].balance, const Money(180000));
    expect(f.points[3].balance, const Money(97000));
  });

  test(
    '31 points, one per day from today to D+30, starting at the balance',
    () {
      final f = run(scheduled: byHand, dailyVariable: 1000);

      expect(f.points, hasLength(31));
      expect(f.points.first.date, DateTime(2026, 11, 27));
      expect(f.points.first.balance, const Money(100000));
      expect(f.points.last.date, DateTime(2026, 12, 27));
      expect(f.points[4].balance, const Money(296000));
      expect(f.points[5].balance, const Money(205000));
    },
  );

  test('scheduled payments become dated events with their signed amount', () {
    final f = run(scheduled: byHand, dailyVariable: 1000);

    expect(f.events.map((e) => e.date), [
      DateTime(2026, 12, 1),
      DateTime(2026, 12, 2),
    ]);
    expect(f.events.map((e) => e.amount), [
      const Money(200000),
      const Money(-90000),
    ]);
  });

  test('a weekly recurrence counts every week of the window', () {
    final f = run(
      scheduled: [
        payment(
          'gym',
          DateTime(2026, 11, 29),
          -1000,
          preset: RecurrencePreset.weekly,
        ),
      ],
    );

    // D+2, D+9, D+16, D+23 and D+30.
    expect(f.events.map((e) => e.date), [
      DateTime(2026, 11, 29),
      DateTime(2026, 12, 6),
      DateTime(2026, 12, 13),
      DateTime(2026, 12, 20),
      DateTime(2026, 12, 27),
    ]);
    expect(f.points[30].balance, const Money(95000));
  });

  test('payments of another account are ignored', () {
    final f = run(
      scheduled: [
        payment('other', DateTime(2026, 12, 1), -50000, accountId: 'b'),
      ],
    );

    expect(f.events, isEmpty);
    expect(f.points[30].balance, const Money(100000));
  });

  test('an annual habit is a dated event that lowers the balance', () {
    final f = run(
      habits: [
        AnnualHabitOccurrence(
          date: DateTime(2026, 12, 14),
          amount: const Money(6000),
        ),
      ],
    );

    expect(f.events.map((e) => e.date), [DateTime(2026, 12, 14)]);
    expect(f.events.single.amount, const Money(-6000));
    expect(f.points[16].balance, const Money(100000));
    expect(f.points[17].balance, const Money(94000));
  });

  test('includeVariable false removes the variable part', () {
    final f = run(
      scheduled: byHand,
      dailyVariable: 1000,
      includeVariable: false,
    );

    expect(f.points[3].balance, const Money(100000));
    expect(f.points[30].balance, const Money(210000));
  });

  test('the variable part uses the coefficient of each day\'s month', () {
    final coefficients = [...flat]..[11] = 2;
    final f = run(dailyVariable: 1000, coefficients: coefficients);

    // 3 days of November at 10 EUR, 27 days of December at 20 EUR.
    expect(f.points[3].balance, const Money(97000));
    expect(f.points[30].balance, const Money(100000 - 3000 - 54000));
  });
}
