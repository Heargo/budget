import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/forecast/month_forecast.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

final today = DateTime(2026, 11, 27);

Transaction tx(
  String id,
  DateTime date,
  int cents, {
  String account = 'a',
  String? transferId,
  String? scheduledPaymentId,
}) => Transaction(
  id: id,
  accountId: account,
  date: date,
  amount: Money(cents),
  label: id,
  source: TransactionSource.manual,
  transferId: transferId,
  scheduledPaymentId: scheduledPaymentId,
);

ScheduledPayment scheduled(
  String id,
  DateTime start,
  int cents, {
  String account = 'a',
  ScheduledPaymentKind kind = ScheduledPaymentKind.bill,
  RecurrencePreset preset = RecurrencePreset.monthly,
  DateTime? materializedThrough,
}) => ScheduledPayment(
  id: id,
  accountId: account,
  amount: Money(cents),
  label: id,
  kind: kind,
  recurrence: preset.toRecurrence(start: start),
  materializedThrough: materializedThrough,
);

/// Account "a": Aug+Sep+Oct (92 days) hold 3 680 EUR of variable expenses,
/// 1 000 EUR spent so far in November, a 54.20 EUR bill due on the 30th.
/// July (outside the 3 previous months) holds 5 000 EUR that must be ignored.
List<Transaction> baseTransactions() => [
  tx('jul', DateTime(2026, 7, 15), -500000),
  tx('aug', DateTime(2026, 8, 10), -100000),
  tx('sep', DateTime(2026, 9, 10), -120000),
  tx('oct', DateTime(2026, 10, 10), -148000),
  tx('nov-1', DateTime(2026, 11, 5), -60000),
  tx('nov-2', DateTime(2026, 11, 20), -40000),
];

List<ScheduledPayment> baseScheduled() => [
  scheduled('insurance', DateTime(2026, 11, 30), -5420),
];

MonthForecast forecast({
  List<Transaction>? transactions,
  List<ScheduledPayment>? scheduledPayments,
  AccountFilter filter = const AccountFilter.all(),
  double coefficient = 1,
}) => forecastMonth(
  today: today,
  transactions: transactions ?? baseTransactions(),
  scheduled: scheduledPayments ?? baseScheduled(),
  accountFilter: filter,
  seasonalCoefficient: coefficient,
);

void main() {
  group('forecastMonth', () {
    test('adds spent, daily average over remaining days, and bills', () {
      final f = forecast();
      expect(f.spent, const Money(100000));
      expect(f.variableDailyAverage, const Money(4000));
      expect(f.remainingDays, 3);
      expect(f.remainingScheduled, const Money(5420));
      expect(f.habitsPart, const Money(0));
      expect(f.total, const Money(117420));
    });

    test('applies the seasonal coefficient to the variable part only', () {
      final f = forecast(coefficient: 1.06);
      expect(f.total, const Money(118140));
      expect(f.spent, const Money(100000));
      expect(f.remainingScheduled, const Money(5420));
    });

    test('transfers count neither as spending nor in the average', () {
      final f = forecast(
        transactions: [
          ...baseTransactions(),
          tx('t-out', DateTime(2026, 9, 3), -90000, transferId: 'tr-1'),
          tx(
            't-in',
            DateTime(2026, 9, 3),
            90000,
            account: 'b',
            transferId: 'tr-1',
          ),
          tx('t-nov', DateTime(2026, 11, 10), -50000, transferId: 'tr-2'),
        ],
      );
      expect(f.spent, const Money(100000));
      expect(f.variableDailyAverage, const Money(4000));
      expect(f.total, const Money(117420));
    });

    test('scheduled transfers and income are not forecast expenses', () {
      final f = forecast(
        scheduledPayments: [
          ...baseScheduled(),
          scheduled(
            'salary',
            DateTime(2026, 11, 28),
            265000,
            kind: ScheduledPaymentKind.income,
          ),
          scheduled(
            'move',
            DateTime(2026, 11, 29),
            -40000,
            kind: ScheduledPaymentKind.transfer,
          ),
        ],
      );
      expect(f.remainingScheduled, const Money(5420));
      expect(f.total, const Money(117420));
    });

    test('an already materialized bill counts once, as spent', () {
      final rent = scheduled(
        'rent',
        DateTime(2026, 10, 20),
        -20000,
        materializedThrough: DateTime(2026, 11, 20),
      );
      final f = forecast(
        transactions: [
          ...baseTransactions(),
          tx(
            'rent-oct',
            DateTime(2026, 10, 20),
            -20000,
            scheduledPaymentId: 'rent',
          ),
          tx(
            'rent-nov',
            DateTime(2026, 11, 20),
            -20000,
            scheduledPaymentId: 'rent',
          ),
        ],
        scheduledPayments: [...baseScheduled(), rent],
      );
      // Scheduled operations are spending, but not "variable" spending.
      expect(f.spent, const Money(120000));
      expect(f.variableDailyAverage, const Money(4000));
      expect(f.remainingScheduled, const Money(5420));
      expect(f.total, const Money(137420));
    });

    test('an occurrence up to materializedThrough is not recounted', () {
      final early = scheduled(
        'early',
        DateTime(2026, 11, 29),
        -9000,
        materializedThrough: DateTime(2026, 11, 29),
      );
      final f = forecast(scheduledPayments: [...baseScheduled(), early]);
      expect(f.remainingScheduled, const Money(5420));
      expect(f.total, const Money(117420));
    });

    test('counts every remaining occurrence of a recurrence in the month', () {
      final weekly = scheduled(
        'weekly',
        DateTime(2026, 11, 14),
        -1000,
        preset: RecurrencePreset.weekly,
      );
      // 14 and 21 are past; 28 is remaining (and so would be 5 Dec, not this month).
      final f = forecast(scheduledPayments: [weekly]);
      expect(f.remainingScheduled, const Money(1000));
    });

    test('account filter restricts transactions and scheduled payments', () {
      final transactions = [
        ...baseTransactions(),
        tx('b-hist', DateTime(2026, 9, 20), -92000, account: 'b'),
        tx('b-nov', DateTime(2026, 11, 8), -30000, account: 'b'),
      ];
      final payments = [
        ...baseScheduled(),
        scheduled('b-bill', DateTime(2026, 11, 29), -1000, account: 'b'),
      ];

      final onlyA = forecast(
        transactions: transactions,
        scheduledPayments: payments,
        filter: const AccountFilter.account('a'),
      );
      expect(onlyA.total, const Money(117420));

      final onlyB = forecast(
        transactions: transactions,
        scheduledPayments: payments,
        filter: const AccountFilter.account('b'),
      );
      expect(onlyB.spent, const Money(30000));
      expect(onlyB.variableDailyAverage, const Money(1000));
      expect(onlyB.remainingScheduled, const Money(1000));
      expect(onlyB.total, const Money(34000));

      final all = forecast(
        transactions: transactions,
        scheduledPayments: payments,
      );
      expect(all.spent, const Money(130000));
      expect(all.variableDailyAverage, const Money(5000));
      expect(all.remainingScheduled, const Money(6420));
      expect(all.total, const Money(151420));
    });

    test('without history the daily average is zero', () {
      final f = forecast(
        transactions: [tx('nov', DateTime(2026, 11, 5), -60000)],
        scheduledPayments: const [],
      );
      expect(f.variableDailyAverage, const Money(0));
      expect(f.total, const Money(60000));
    });
  });
}
