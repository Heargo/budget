import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/monthly_trend.dart';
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

void main() {
  final transactions = [
    _tx('may', DateTime(2026, 5, 20), -9999),
    _tx('jun', DateTime(2026, 6, 1), -10000),
    _tx('jul-a', DateTime(2026, 7, 5), -20000),
    _tx('jul-b', DateTime(2026, 7, 31), -500),
    _tx('aug', DateTime(2026, 8, 15), -30000),
    _tx('sep', DateTime(2026, 9, 30), -40000),
    _tx('oct', DateTime(2026, 10, 3), -50000),
    _tx('nov', DateTime(2026, 11, 3), -60000),
    _tx('nov-income', DateTime(2026, 11, 4), 99900),
    _tx('oct-income', DateTime(2026, 10, 4), 77700),
    _tx('nov-transfer', DateTime(2026, 11, 5), -7000, transferId: 't1'),
  ];

  test('returns the 6 months June to November, oldest first', () {
    final trend = monthlyTrend(
      transactions,
      _today,
      forecast: const Money(100000),
    );

    expect(
      [for (final m in trend) m.month],
      [
        DateTime(2026, 6),
        DateTime(2026, 7),
        DateTime(2026, 8),
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ],
    );
    expect(
      [for (final m in trend.take(5)) m.actual],
      [
        const Money(10000),
        const Money(20500),
        const Money(30000),
        const Money(40000),
        const Money(50000),
      ],
    );
  });

  test('past months have no forecast part', () {
    final trend = monthlyTrend(
      transactions,
      _today,
      forecast: const Money(100000),
    );

    for (final m in trend.take(5)) {
      expect(m.projected, const Money(0), reason: '${m.month}');
    }
  });

  test('the current month is the spent amount plus forecast minus spent', () {
    final trend = monthlyTrend(
      transactions,
      _today,
      forecast: const Money(100000),
    );

    expect(trend.last.actual, const Money(60000));
    expect(trend.last.projected, const Money(40000));
  });

  test('income and transfers are excluded', () {
    final trend = monthlyTrend(
      transactions,
      _today,
      forecast: const Money(100000),
    );

    expect(trend.last.actual, const Money(60000));
    expect(trend[4].actual, const Money(50000));
  });

  test('a forecast under the spent amount gives no forecast part', () {
    final trend = monthlyTrend(
      transactions,
      _today,
      forecast: const Money(50000),
    );

    expect(trend.last.actual, const Money(60000));
    expect(trend.last.projected, const Money(0));
  });

  test('crosses the year boundary', () {
    final trend = monthlyTrend(
      [_tx('sep', DateTime(2025, 9, 10), -1234)],
      DateTime(2026, 2, 10),
      forecast: const Money(0),
    );

    expect(trend.first.month, DateTime(2025, 9));
    expect(trend.first.actual, const Money(1234));
    expect(trend.last.month, DateTime(2026, 2));
  });
}
