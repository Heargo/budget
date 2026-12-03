import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/gap_review.dart';
import 'package:flutter_test/flutter_test.dart';

const _acc = 'acc-checking';
final _today = DateTime(2026, 11, 27);

Transaction _entry(
  String id,
  DateTime date,
  int cents, {
  required TransactionSource source,
}) => Transaction(
  id: id,
  accountId: _acc,
  date: date,
  amount: Money(cents),
  label: 'Ajustement de solde',
  source: source,
);

GapReview _point(List<Transaction> entries) => pointAccount(
  accountId: _acc,
  entries: entries,
  bank: const [],
  from: DateTime(2026, 11, 1),
  today: _today,
  toleranceDays: 7,
  rejected: const {},
);

void main() {
  test('an adjustment of more than 5 days is never absent from the bank', () {
    final review = _point([
      _entry(
        'adj',
        DateTime(2026, 11, 10),
        -4500,
        source: TransactionSource.adjustment,
      ),
      _entry(
        'man',
        DateTime(2026, 11, 10),
        -4500,
        source: TransactionSource.manual,
      ),
    ]);

    expect(review.absentFromBank.map((e) => e.id), ['man']);
  });

  test('an adjustment of today is never pending at the bank', () {
    final review = _point([
      _entry('adj', _today, -4500, source: TransactionSource.adjustment),
      _entry('man', _today, -4500, source: TransactionSource.manual),
    ]);

    expect(review.pendingAtBank.map((e) => e.id), ['man']);
    expect(review.absentFromBank, isEmpty);
  });

  test('an adjustment cancels the before-period part of the breakdown', () {
    final review = _point([
      _entry('adj', _today, -4500, source: TransactionSource.adjustment),
    ]);

    // App 1 000,00 − 45,00 against a bank at 955,00: nothing left to explain.
    final breakdown = review.breakdown(
      appBalance: const Money(95500),
      bankBalance: const Money(95500),
    );
    expect(breakdown.beforePeriod, const Money(0));
    expect(breakdown.pending, const Money(0));
    expect(breakdown.isExplained, isTrue);
  });
}
