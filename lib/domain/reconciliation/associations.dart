import '../forecast/account_filter.dart';
import '../model/transaction.dart';
import '../money.dart';
import '../operations/operations_list.dart' show normalizeSearch;
import 'reconciliation.dart';

/// A stored bank transaction and the operation carrying its reference.
class BankHistoryItem {
  const BankHistoryItem({required this.bank, this.entry});

  final BankTransaction bank;
  final Transaction? entry;
}

/// Which bank transactions the Associations screen lists.
enum AssociationStatus { all, unentered, linked }

/// What the Associations screen shows; usable as a provider family key.
class AssociationsFilter {
  const AssociationsFilter({
    this.status = AssociationStatus.all,
    this.account = const AccountFilter.all(),
    this.query = '',
  });

  final AssociationStatus status;
  final AccountFilter account;
  final String query;

  @override
  bool operator ==(Object other) =>
      other is AssociationsFilter &&
      other.status == status &&
      other.account == account &&
      other.query == query;

  @override
  int get hashCode => Object.hash(status, account, query);
}

/// The bank transactions of one bank day.
class AssociationDay {
  const AssociationDay({
    required this.day,
    required this.debits,
    required this.rows,
  });

  final DateTime day;

  /// Sum of the day's debits (at most zero); credits do not count.
  final Money debits;
  final List<BankHistoryItem> rows;
}

class AssociationsView {
  const AssociationsView({
    required this.days,
    required this.shown,
    required this.total,
    required this.linked,
    required this.unentered,
    required this.unenteredAll,
    required this.lastSync,
  });

  /// Newest day first.
  final List<AssociationDay> days;

  /// Lines listed (after the status, account and search filters).
  final int shown;

  /// Lines of the account scope, whatever the status and the search.
  final int total;
  final int linked;
  final int unentered;

  /// Lines without operation, every account.
  final int unenteredAll;
  final DateTime? lastSync;
}

/// Filters [history] (newest first) and groups it by bank day.
AssociationsView buildAssociations({
  required List<BankHistoryItem> history,
  required AssociationsFilter filter,
  required DateTime? lastSync,
}) {
  final scope = [
    for (final h in history)
      if (filter.account.matches(h.bank.accountId)) h,
  ];
  final linked = scope.where((h) => h.entry != null).length;
  final query = normalizeSearch(filter.query.trim());
  final shown = [
    for (final h in scope)
      if (switch (filter.status) {
            AssociationStatus.all => true,
            AssociationStatus.unentered => h.entry == null,
            AssociationStatus.linked => h.entry != null,
          } &&
          (query.isEmpty ||
              normalizeSearch(h.bank.rawLabel).contains(query) ||
              normalizeSearch(h.entry?.label ?? '').contains(query)))
        h,
  ];

  final byDay = <DateTime, List<BankHistoryItem>>{};
  for (final h in shown) {
    final d = h.bank.bookingDate;
    byDay.putIfAbsent(DateTime(d.year, d.month, d.day), () => []).add(h);
  }
  final days = [
    for (final e in byDay.entries)
      AssociationDay(
        day: e.key,
        debits: Money(
          e.value
              .where((h) => h.bank.amount.cents < 0)
              .fold(0, (sum, h) => sum + h.bank.amount.cents),
        ),
        rows: e.value,
      ),
  ]..sort((a, b) => b.day.compareTo(a.day));

  return AssociationsView(
    days: days,
    shown: shown.length,
    total: scope.length,
    linked: linked,
    unentered: scope.length - linked,
    unenteredAll: history.where((h) => h.entry == null).length,
    lastSync: lastSync,
  );
}
