import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/stats/savings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/savings_fixtures.dart';

// Contract (lib/domain/stats/savings.dart):
//   enum SavingsMode { all, savings }
//   enum SavingsUnit { month, year }
//   class SavingsPeriod { DateTime start; Money income, expenses, deposits,
//     withdrawals, interest, value; bool isCurrent; }
//     magnitudes are >= 0 ; value is signed: income - expenses (all) or
//     deposits - withdrawals + interest (savings). income, expenses are always
//     those of all accounts, transfers excluded.
//   savingsByPeriod(transactions, accounts, mode, unit, today) -> oldest first
//   class SavingsTotals { Money total, average; int? rate }
//   savingsTotals(periods) ; rate = round(total / sum(income) * 100), null
//     when there is no income.

final _today = DateTime(2026, 11, 27);
final _accounts = [currentAccount, jointAccount, savingsAccount];

List<SavingsPeriod> _by(
  SavingsMode mode,
  SavingsUnit unit, {
  DateTime? today,
}) => savingsByPeriod(savingsHistory(), _accounts, mode, unit, today ?? _today);

List<int> _values(List<SavingsPeriod> periods) => [
  for (final p in periods) p.value.cents,
];

void main() {
  group('all accounts, by month', () {
    test('12 months from December 2025 to November 2026, oldest first', () {
      final periods = _by(SavingsMode.all, SavingsUnit.month);

      expect(periods, hasLength(12));
      expect(periods.first.start, DateTime(2025, 12));
      expect(periods.last.start, DateTime(2026, 11));
      expect(
        [for (final p in periods) p.isCurrent],
        [...List.filled(11, false), true],
      );
    });

    test('income - expenses; the transfers are not counted', () {
      final periods = _by(SavingsMode.all, SavingsUnit.month);
      final march = periods[3];

      expect(march.start, DateTime(2026, 3));
      expect(march.income, const Money(265000));
      expect(march.expenses, const Money(213000));
      expect(march.value, const Money(52000));
    });

    test('a month with more expenses than income is negative; interest is '
        'income', () {
      final december = _by(SavingsMode.all, SavingsUnit.month).first;

      expect(december.income, const Money(319200));
      expect(december.expenses, const Money(339000));
      expect(december.value, const Money(-19800));
    });

    test('the values of the 12 months; months without movement are 0', () {
      expect(_values(_by(SavingsMode.all, SavingsUnit.month)), [
        -19800, 0, 0, 52000, 0, 0, 0, 24500, 0, 0, 0, 30000, //
      ]);
    });

    test('a withdrawal transfer received by the current account is not '
        'income', () {
      final july = _by(SavingsMode.all, SavingsUnit.month)[7];

      expect(july.income, const Money(265000));
      expect(july.value, const Money(24500));
    });

    test('totals: total 867 €, average 72,25 €, rate 8 %', () {
      final totals = savingsTotals(_by(SavingsMode.all, SavingsUnit.month));

      expect(totals.total, const Money(86700));
      expect(totals.average, const Money(7225));
      expect(totals.rate, 8);
    });

    test('the window follows today: in December 2026 it starts in January', () {
      final periods = _by(
        SavingsMode.all,
        SavingsUnit.month,
        today: DateTime(2026, 12, 2),
      );

      expect(periods.first.start, DateTime(2026, 1));
      expect(periods.last.start, DateTime(2026, 12));
      expect(periods.last.isCurrent, isTrue);
      expect(periods.last.value, const Money(0));
    });

    test('a transaction older than the 12 months is left out', () {
      final periods = savingsByPeriod(
        [
          ...savingsHistory(),
          Transaction(
            id: 'old',
            accountId: currentId,
            date: DateTime(2025, 11, 30),
            amount: const Money(999900),
            label: 'old',
            source: TransactionSource.manual,
          ),
        ],
        _accounts,
        SavingsMode.all,
        SavingsUnit.month,
        _today,
      );

      expect(_values(periods).first, -19800);
      expect(periods, hasLength(12));
    });
  });

  group('savings accounts, by month', () {
    test('deposits - withdrawals + interest', () {
      final periods = _by(SavingsMode.savings, SavingsUnit.month);

      expect(_values(periods), [
        44200, 0, 0, 30000, 0, 0, 0, -60000, 0, 0, 0, 30000, //
      ]);
    });

    test('the parts of a period: December has a deposit and interest, July '
        'a withdrawal', () {
      final periods = _by(SavingsMode.savings, SavingsUnit.month);

      expect(periods[0].deposits, const Money(30000));
      expect(periods[0].withdrawals, const Money(0));
      expect(periods[0].interest, const Money(14200));
      expect(periods[7].deposits, const Money(0));
      expect(periods[7].withdrawals, const Money(60000));
      expect(periods[7].interest, const Money(0));
    });

    test('a deposit 300, a withdrawal 600 and interest 142 make -158', () {
      final periods = savingsByPeriod(
        [
          Transaction(
            id: 'dep',
            accountId: savingsId,
            date: DateTime(2026, 5, 2),
            amount: const Money(30000),
            label: 'dep',
            source: TransactionSource.manual,
            transferId: 't1',
          ),
          Transaction(
            id: 'dep-src',
            accountId: currentId,
            date: DateTime(2026, 5, 2),
            amount: const Money(-30000),
            label: 'dep',
            source: TransactionSource.manual,
            transferId: 't1',
          ),
          Transaction(
            id: 'wd',
            accountId: savingsId,
            date: DateTime(2026, 5, 20),
            amount: const Money(-60000),
            label: 'wd',
            source: TransactionSource.manual,
            transferId: 't2',
          ),
          Transaction(
            id: 'wd-dst',
            accountId: currentId,
            date: DateTime(2026, 5, 20),
            amount: const Money(60000),
            label: 'wd',
            source: TransactionSource.manual,
            transferId: 't2',
          ),
          Transaction(
            id: 'int',
            accountId: savingsId,
            date: DateTime(2026, 5, 31),
            amount: const Money(14200),
            label: 'int',
            source: TransactionSource.manual,
          ),
        ],
        _accounts,
        SavingsMode.savings,
        SavingsUnit.month,
        _today,
      );

      final may = periods.firstWhere((p) => p.start == DateTime(2026, 5));
      expect(may.deposits, const Money(30000));
      expect(may.withdrawals, const Money(60000));
      expect(may.interest, const Money(14200));
      expect(may.value, const Money(-15800));
    });

    test('a transfer to another account type is not a deposit', () {
      // March: 100 € moved to the joint account, 300 € to the savings one.
      final march = _by(SavingsMode.savings, SavingsUnit.month)[3];

      expect(march.deposits, const Money(30000));
      expect(march.value, const Money(30000));
    });

    test('totals: total 442 €, rate 4 % of the income of all accounts', () {
      final totals = savingsTotals(_by(SavingsMode.savings, SavingsUnit.month));

      expect(totals.total, const Money(44200));
      expect(totals.rate, 4);
    });

    test('without a savings account every value is 0', () {
      final periods = savingsByPeriod(
        savingsHistory(),
        [currentAccount, jointAccount],
        SavingsMode.savings,
        SavingsUnit.month,
        _today,
      );

      expect(_values(periods), List.filled(12, 0));
    });
  });

  group('by year', () {
    test('one period per year, from the first year of the history to the '
        'current one', () {
      final periods = _by(SavingsMode.all, SavingsUnit.year);

      expect(
        [for (final p in periods) p.start],
        [DateTime(2024), DateTime(2025), DateTime(2026)],
      );
      expect([for (final p in periods) p.isCurrent], [false, false, true]);
    });

    test('all accounts: 2024 +300 €, 2025 +802 €, 2026 +1 065 €', () {
      expect(_values(_by(SavingsMode.all, SavingsUnit.year)), [
        30000,
        80200,
        106500,
      ]);
    });

    test('savings accounts: 2024 0, 2025 +442 €, 2026 0 (300 + 300 deposited, '
        '600 withdrawn)', () {
      expect(_values(_by(SavingsMode.savings, SavingsUnit.year)), [
        0,
        44200,
        0,
      ]);
    });

    test('totals: total 2 167 €, rate 13 % of 16 992 € income', () {
      final totals = savingsTotals(_by(SavingsMode.all, SavingsUnit.year));

      expect(totals.total, const Money(216700));
      expect(totals.rate, 13);
    });

    test('savings totals by year: 442 €, rate 3 %', () {
      final totals = savingsTotals(_by(SavingsMode.savings, SavingsUnit.year));

      expect(totals.total, const Money(44200));
      expect(totals.rate, 3);
    });
  });

  test('no income: the rate is null', () {
    final totals = savingsTotals(
      savingsByPeriod(
        const [],
        _accounts,
        SavingsMode.all,
        SavingsUnit.month,
        _today,
      ),
    );

    expect(totals.total, const Money(0));
    expect(totals.rate, isNull);
  });
}
