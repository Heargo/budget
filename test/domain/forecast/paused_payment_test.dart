import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/forecast/balance_forecast.dart';
import 'package:budget/domain/forecast/month_forecast.dart';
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

ScheduledPayment bill({required bool active}) => ScheduledPayment(
  id: 'sp-01',
  accountId: 'a',
  amount: const Money(-5420),
  label: 'Assurance auto',
  kind: ScheduledPaymentKind.bill,
  recurrence: RecurrencePreset.quarterly.toRecurrence(
    start: DateTime(2026, 11, 30),
  ),
  active: active,
);

void main() {
  test('a scheduled payment is active by default, and copyWith can pause it '
      'without losing the rest', () {
    final p = ScheduledPayment(
      id: 'sp-01',
      accountId: 'a',
      amount: const Money(-5420),
      label: 'Assurance auto',
      kind: ScheduledPaymentKind.bill,
      recurrence: RecurrencePreset.monthly.toRecurrence(
        start: DateTime(2026, 11, 30),
      ),
    );

    expect(p.active, isTrue);
    final paused = p.copyWith(active: false);
    expect(paused.active, isFalse);
    expect(paused.label, 'Assurance auto');
    expect(paused.amount, const Money(-5420));
    expect(paused.copyWith(materializedThrough: today).active, isFalse);
  });

  test('the month forecast counts the 54,20 EUR bill due on the 30th when '
      'active, and not when paused', () {
    MonthForecast run(bool active) => forecastMonth(
      today: today,
      transactions: const [],
      scheduled: [bill(active: active)],
      accountFilter: const AccountFilter.account('a'),
    );

    expect(run(true).remainingScheduled, const Money(5420));
    expect(run(false).remainingScheduled, const Money(0));
    expect(run(false).total, const Money(0));
  });

  test('the 30-day balance forecast has the 54,20 EUR event when active and '
      'no event when paused', () {
    BalanceForecast run(bool active) => forecastBalance(
      account: account,
      balance: const Money(100000),
      today: today,
      scheduled: [bill(active: active)],
      habits: const [],
      dailyVariable: const Money(0),
      coefficients: List<double>.filled(12, 1),
      includeVariable: false,
    );

    expect(run(true).events.map((e) => e.amount), [const Money(-5420)]);
    expect(run(true).points.last.balance, const Money(94580));
    expect(run(false).events, isEmpty);
    expect(run(false).points.last.balance, const Money(100000));
  });
}
