import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/cumulative_series.dart';
import 'package:budget/domain/stats/daily_spending.dart';
import 'package:budget/domain/stats/spending_comparison.dart';
import 'package:flutter_test/flutter_test.dart';

Transaction _tx(String id, DateTime date, int cents, {String? transferId}) =>
    Transaction(
      id: id,
      accountId: 'acc',
      date: date,
      amount: Money(cents),
      label: id,
      source: TransactionSource.manual,
      transferId: transferId,
    );

final _today = DateTime(2026, 11, 27);
final _month = DateTime(2026, 11);

void main() {
  group('cumulativeSeries', () {
    final transactions = [
      _tx('a', DateTime(2026, 11, 3), -1000),
      _tx('b', DateTime(2026, 11, 3), -500),
      _tx('c', DateTime(2026, 11, 10), -2000),
      _tx('income', DateTime(2026, 11, 5), 9999),
      _tx('transfer', DateTime(2026, 11, 6), -700, transferId: 't1'),
      _tx('october', DateTime(2026, 10, 31), -5000),
      _tx('future', DateTime(2026, 11, 28), -8000),
    ];

    test('has 27 points, one per day up to today, the last being the spent '
        'amount', () {
      final series = cumulativeSeries(
        transactions,
        _month,
        _today,
        forecast: const Money(6000),
      );

      expect(series.actual, hasLength(27));
      expect(series.actual.first.day, 1);
      expect(series.actual.first.amount, const Money(0));
      expect(series.actual[2].day, 3);
      expect(series.actual[2].amount, const Money(1500));
      expect(series.actual[9].amount, const Money(3500));
      expect(series.actual.last.day, 27);
      expect(series.actual.last.amount, const Money(3500));
    });

    test('the projection links (27, spent) to (30, forecast)', () {
      final series = cumulativeSeries(
        transactions,
        _month,
        _today,
        forecast: const Money(6000),
      );

      expect(series.projection, hasLength(2));
      expect(series.projection.first.day, 27);
      expect(series.projection.first.amount, const Money(3500));
      expect(series.projection.last.day, 30);
      expect(series.projection.last.amount, const Money(6000));
    });
  });

  group('comparisons', () {
    test('vs the 3-month average: signed percent, same days of the month', () {
      final transactions = [
        _tx('aug', DateTime(2026, 8, 5), -30000),
        _tx('sep', DateTime(2026, 9, 10), -60000),
        _tx('oct', DateTime(2026, 10, 3), -90000),
        // After the 27th: not compared yet.
        _tx('oct-late', DateTime(2026, 10, 29), -99999),
        _tx('nov', DateTime(2026, 11, 9), -90000),
      ];

      expect(vsThreeMonthAverage(transactions, _today), 50);
    });

    test('vs the average: negative when spending less', () {
      final transactions = [
        _tx('aug', DateTime(2026, 8, 5), -50000),
        _tx('sep', DateTime(2026, 9, 10), -50000),
        _tx('oct', DateTime(2026, 10, 3), -50000),
        _tx('nov', DateTime(2026, 11, 9), -40000),
      ];

      expect(vsThreeMonthAverage(transactions, _today), -20);
    });

    test('vs the same month last year: signed percent', () {
      final transactions = [
        _tx('nov-2025', DateTime(2025, 11, 5), -25000),
        _tx('nov-2025-late', DateTime(2025, 11, 28), -12500),
        _tx('nov', DateTime(2026, 11, 9), -30000),
      ];

      expect(vsSameMonthLastYear(transactions, _today), 20);
    });

    test('no reference spending: no percentage', () {
      final transactions = [_tx('nov', DateTime(2026, 11, 9), -30000)];

      expect(vsThreeMonthAverage(transactions, _today), isNull);
      expect(vsSameMonthLastYear(transactions, _today), isNull);
    });
  });

  group('lastDaysSpending', () {
    test('7 bars from 21 to 27 Nov, spending as positive amounts', () {
      final transactions = [
        _tx('before', DateTime(2026, 11, 20), -4200),
        _tx('d22', DateTime(2026, 11, 22), -1280),
        _tx('d26a', DateTime(2026, 11, 26), -2000),
        _tx('d26b', DateTime(2026, 11, 26), -340),
        _tx('d27', DateTime(2026, 11, 27), -420),
        _tx('income', DateTime(2026, 11, 27), 5000),
        _tx('transfer', DateTime(2026, 11, 24), -999, transferId: 't'),
      ];

      final days = lastDaysSpending(transactions, _today);

      expect(days.map((d) => d.date).toList(), [
        for (var d = 21; d <= 27; d++) DateTime(2026, 11, d),
      ]);
      expect(days.map((d) => d.amount.cents).toList(), [
        0,
        1280,
        0,
        0,
        0,
        2340,
        420,
      ]);
    });
  });
}
