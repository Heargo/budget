import '../dashboard/period.dart';
import '../forecast/account_filter.dart';
import '../model/category.dart';
import '../model/transaction.dart';
import '../money.dart';

enum OperationType { all, expense, income, transfer }

/// What the operations list shows; usable as a provider family key.
class OperationsFilter {
  OperationsFilter({
    DateTime? month,
    Period? period,
    this.account = const AccountFilter.all(),
    this.type = OperationType.all,
    this.query = '',
  }) : period =
           period ??
           Period.containing(PeriodUnit.month, month ?? DateTime(2000));

  /// The period shown (a month when built from [month]).
  final Period period;
  final AccountFilter account;
  final OperationType type;
  final String query;

  @override
  bool operator ==(Object other) =>
      other is OperationsFilter &&
      other.period == period &&
      other.account == account &&
      other.type == type &&
      other.query == query;

  @override
  int get hashCode => Object.hash(period, account, type, query);
}

/// One line of the list: a transaction, or a transfer seen once through its
/// debit movement (its only one when the other account is not here).
class OperationRow {
  const OperationRow({
    required this.id,
    required this.transaction,
    this.toAccountId,
    this.lone = false,
  });

  /// The transaction id (the debit movement for a transfer).
  final String id;
  final Transaction transaction;

  /// The receiving account of a transfer; null otherwise.
  final String? toAccountId;

  /// A transfer whose other account is on the other phone.
  final bool lone;
}

class OperationDay {
  const OperationDay({
    required this.day,
    required this.expenses,
    required this.rows,
  });

  final DateTime day;

  /// Positive sum of the day's expenses.
  final Money expenses;
  final List<OperationRow> rows;
}

class OperationsView {
  const OperationsView({required this.days, required this.total});

  /// Newest day first.
  final List<OperationDay> days;

  /// Positive sum of the visible expenses.
  final Money total;
}

const _accents = {
  'àâä': 'a',
  'ç': 'c',
  'éèêë': 'e',
  'îï': 'i',
  'ôö': 'o',
  'ùûü': 'u',
  'ÿ': 'y',
};

/// Lower case without French accents, for searching.
String normalizeSearch(String text) {
  var out = text.toLowerCase();
  _accents.forEach((from, to) {
    for (final c in from.split('')) {
      out = out.replaceAll(c, to);
    }
  });
  return out;
}

/// Builds the filtered, day-grouped list from every transaction (newest
/// first, as the repository gives them).
OperationsView buildOperations({
  required List<Transaction> transactions,
  required List<Category> categories,
  required OperationsFilter filter,
}) {
  final categoryNames = {for (final c in categories) c.id: c.name};
  final query = normalizeSearch(filter.query.trim());

  final credits = <String, Transaction>{};
  final debits = <String>{};
  for (final t in transactions) {
    final id = t.transferId;
    if (id == null) continue;
    if (t.amount.cents >= 0) {
      credits[id] = t;
    } else {
      debits.add(id);
    }
  }

  final rows = <OperationRow>[];
  for (final t in transactions) {
    if (!filter.period.contains(t.date)) continue;
    final transferId = t.transferId;
    final OperationRow row;
    if (transferId == null) {
      row = OperationRow(id: t.id, transaction: t);
    } else {
      final incoming = t.amount.cents >= 0;
      if (incoming && debits.contains(transferId)) continue;
      row = OperationRow(
        id: t.id,
        transaction: t,
        toAccountId: incoming ? null : credits[transferId]?.accountId,
        lone: incoming || !credits.containsKey(transferId),
      );
    }
    final accountMatches =
        filter.account.matches(t.accountId) ||
        (row.toAccountId != null && filter.account.matches(row.toAccountId!));
    if (!accountMatches) continue;
    final typeMatches = switch (filter.type) {
      OperationType.all => true,
      OperationType.expense => transferId == null && t.amount.cents < 0,
      OperationType.income => transferId == null && t.amount.cents >= 0,
      OperationType.transfer => transferId != null,
    };
    if (!typeMatches) continue;
    if (query.isNotEmpty) {
      final haystack = normalizeSearch(
        '${t.label} ${categoryNames[t.categoryId] ?? ''}',
      );
      if (!haystack.contains(query)) continue;
    }
    rows.add(row);
  }

  final byDay = <DateTime, List<OperationRow>>{};
  for (final r in rows) {
    final d = r.transaction.date;
    byDay.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(r);
  }
  final days = [
    for (final e in byDay.entries)
      OperationDay(day: e.key, expenses: _expenses(e.value), rows: e.value),
  ]..sort((a, b) => b.day.compareTo(a.day));
  return OperationsView(days: days, total: _expenses(rows));
}

Money _expenses(List<OperationRow> rows) => Money(
  rows
      .where(
        (r) =>
            r.transaction.transferId == null && r.transaction.amount.cents < 0,
      )
      .fold(0, (sum, r) => sum - r.transaction.amount.cents),
);
