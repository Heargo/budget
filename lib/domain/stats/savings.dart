import '../model/account.dart';
import '../model/transaction.dart';
import '../money.dart';

/// What the statistics "Savings" tab measures.
enum SavingsMode {
  /// Income - expenses of every account, internal transfers left out.
  all,

  /// Deposits - withdrawals + interest of the savings accounts.
  savings,
}

/// The length of a period of the "Savings" tab.
enum SavingsUnit { month, year }

/// One month or year of the "Savings" tab. Magnitudes are never negative;
/// [value] is signed.
class SavingsPeriod {
  const SavingsPeriod({
    required this.start,
    required this.income,
    required this.expenses,
    required this.deposits,
    required this.withdrawals,
    required this.interest,
    required this.value,
    required this.isCurrent,
  });

  /// First day of the month, or January 1st of the year.
  final DateTime start;

  /// Income and expenses of every account, transfers excluded (interest is
  /// income).
  final Money income;
  final Money expenses;

  /// Transfers into the savings accounts.
  final Money deposits;

  /// Money leaving the savings accounts (transfers out, expenses).
  final Money withdrawals;

  /// Income of the savings accounts.
  final Money interest;

  /// Income - expenses (all accounts) or deposits - withdrawals + interest
  /// (savings accounts).
  final Money value;

  /// Whether the period contains today.
  final bool isCurrent;
}

/// The periods of the "Savings" tab, oldest first: the last 12 months
/// (empty ones included) or every year from the first of the history to
/// [today]'s.
List<SavingsPeriod> savingsByPeriod(
  List<Transaction> transactions,
  List<Account> accounts,
  SavingsMode mode,
  SavingsUnit unit,
  DateTime today,
) {
  final byMonth = unit == SavingsUnit.month;
  final firstYear = transactions.isEmpty
      ? today.year
      : transactions
            .map((t) => t.date.year)
            .reduce((a, b) => a < b ? a : b)
            .clamp(0, today.year);
  final count = byMonth ? 12 : today.year - firstYear + 1;
  final first = byMonth
      ? DateTime(today.year, today.month - 11)
      : DateTime(firstYear);

  int? indexOf(DateTime d) {
    final i = byMonth
        ? (d.year - first.year) * 12 + d.month - first.month
        : d.year - first.year;
    return i >= 0 && i < count ? i : null;
  }

  final savingsIds = {
    for (final a in accounts)
      if (a.kind == AccountKind.savings) a.id,
  };
  // A transfer between two savings accounts deposits and withdraws nothing.
  final savingsLegs = <String, int>{};
  for (final t in transactions) {
    final id = t.transferId;
    if (id != null && savingsIds.contains(t.accountId)) {
      savingsLegs[id] = (savingsLegs[id] ?? 0) + 1;
    }
  }

  final income = List.filled(count, 0);
  final expenses = List.filled(count, 0);
  final deposits = List.filled(count, 0);
  final withdrawals = List.filled(count, 0);
  final interest = List.filled(count, 0);
  for (final t in transactions) {
    final i = indexOf(t.date);
    if (i == null) continue;
    final cents = t.amount.cents;
    final transferId = t.transferId;
    if (transferId == null) {
      if (cents > 0) income[i] += cents;
      if (cents < 0) expenses[i] -= cents;
    }
    if (!savingsIds.contains(t.accountId)) continue;
    if (transferId == null) {
      if (cents > 0) interest[i] += cents;
      if (cents < 0) withdrawals[i] -= cents;
    } else if ((savingsLegs[transferId] ?? 0) < 2) {
      if (cents > 0) deposits[i] += cents;
      if (cents < 0) withdrawals[i] -= cents;
    }
  }

  return [
    for (var i = 0; i < count; i++)
      SavingsPeriod(
        start: byMonth
            ? DateTime(first.year, first.month + i)
            : DateTime(first.year + i),
        income: Money(income[i]),
        expenses: Money(expenses[i]),
        deposits: Money(deposits[i]),
        withdrawals: Money(withdrawals[i]),
        interest: Money(interest[i]),
        value: Money(
          mode == SavingsMode.all
              ? income[i] - expenses[i]
              : deposits[i] - withdrawals[i] + interest[i],
        ),
        isCurrent: i == count - 1,
      ),
  ];
}

/// Total, average and rate of a list of periods.
class SavingsTotals {
  const SavingsTotals({
    required this.total,
    required this.average,
    required this.rate,
  });

  final Money total;
  final Money average;

  /// Total over the income of all accounts, in percent; null without income.
  final int? rate;
}

SavingsTotals savingsTotals(List<SavingsPeriod> periods) {
  final total = periods.fold(0, (sum, p) => sum + p.value.cents);
  final income = periods.fold(0, (sum, p) => sum + p.income.cents);
  return SavingsTotals(
    total: Money(total),
    average: Money(periods.isEmpty ? 0 : (total / periods.length).round()),
    rate: income == 0 ? null : (total * 100 / income).round(),
  );
}
