import 'package:drift/drift.dart';

import '../../domain/bank_sync_repository.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import '../db/database.dart';

const _lastSyncKey = 'lastSync';

String _bankId(BankTransaction b) => '${b.accountId}|${b.reference}';

String _key(ReconciliationItem item) => switch (item) {
  BalanceGapItem() => 'gap:${item.accountId}',
};

class DriftBankSyncRepository implements BankSyncRepository {
  DriftBankSyncRepository(this._db);

  final AppDatabase _db;

  @override
  Future<DateTime?> lastSync() async {
    final row = await (_db.select(
      _db.syncState,
    )..where((s) => s.key.equals(_lastSyncKey))).getSingleOrNull();
    return row == null ? null : DateTime.parse(row.value);
  }

  @override
  Future<void> setLastSync(DateTime date) => _db
      .into(_db.syncState)
      .insertOnConflictUpdate(
        SyncStateRow(key: _lastSyncKey, value: date.toIso8601String()),
      );

  @override
  Future<int> importNew(List<BankTransaction> transactions) async {
    var count = 0;
    for (final b in transactions) {
      final known = await (_db.select(
        _db.bankTransactions,
      )..where((r) => r.id.equals(_bankId(b)))).getSingleOrNull();
      if (known != null) {
        // A line stored without its provenance takes it when read again.
        if (known.isEntryReference == null && b.isEntryReference != null) {
          await (_db.update(
            _db.bankTransactions,
          )..where((r) => r.id.equals(known.id))).write(
            BankTransactionsCompanion(
              isEntryReference: Value(b.isEntryReference),
            ),
          );
        }
        continue;
      }
      await _db
          .into(_db.bankTransactions)
          .insert(
            BankTransactionsCompanion.insert(
              id: _bankId(b),
              accountId: b.accountId,
              reference: b.reference,
              bookingDate: b.bookingDate,
              amount: b.amount.cents,
              rawLabel: b.rawLabel,
              isEntryReference: Value(b.isEntryReference),
            ),
          );
      count++;
    }
    return count;
  }

  BankTransaction _bank(BankTransactionRow r) => BankTransaction(
    reference: r.reference,
    accountId: r.accountId,
    bookingDate: r.bookingDate,
    amount: Money(r.amount),
    rawLabel: r.rawLabel,
    isEntryReference: r.isEntryReference,
  );

  @override
  Future<List<BankTransaction>> pending() async {
    final rows =
        await (_db.select(_db.bankTransactions)
              ..where((b) => b.status.equals('pending'))
              ..orderBy([(b) => OrderingTerm.desc(b.bookingDate)]))
            .get();
    return rows.map(_bank).toList();
  }

  Future<void> _setStatus(BankTransaction bank, String status) =>
      (_db.update(_db.bankTransactions)
            ..where((b) => b.id.equals(_bankId(bank))))
          .write(BankTransactionsCompanion(status: Value(status)));

  @override
  Future<void> settle(BankTransaction bank) => _setStatus(bank, 'done');

  @override
  Future<void> reopen(BankTransaction bank) => _setStatus(bank, 'pending');

  @override
  Future<bool> isSettled(BankTransaction bank) async {
    final row = await (_db.select(
      _db.bankTransactions,
    )..where((b) => b.id.equals(_bankId(bank)))).getSingleOrNull();
    return row?.status == 'done';
  }

  @override
  Future<BankTransaction?> find(String reference, {String? accountId}) async {
    final rows =
        await (_db.select(_db.bankTransactions)..where(
              (b) =>
                  b.reference.equals(reference) &
                  (accountId == null
                      ? const Constant(true)
                      : b.accountId.equals(accountId)),
            ))
            .get();
    return rows.isEmpty ? null : _bank(rows.first);
  }

  @override
  Future<void> delete(List<BankTransaction> transactions) =>
      _db.transaction(() async {
        for (final b in transactions) {
          await (_db.delete(
            _db.bankTransactions,
          )..where((r) => r.id.equals(_bankId(b)))).go();
        }
      });

  @override
  Stream<List<BankTransaction>> watchAll() =>
      (_db.select(_db.bankTransactions)
            ..orderBy([(b) => OrderingTerm.desc(b.bookingDate)]))
          .watch()
          .map((rows) => rows.map(_bank).toList());

  @override
  Future<List<BankTransaction>> known(String accountId) async {
    final rows = await (_db.select(
      _db.bankTransactions,
    )..where((b) => b.accountId.equals(accountId))).get();
    return rows.map(_bank).toList();
  }

  @override
  Future<List<LearnedRule>> rules() async {
    final rows = await _db.select(_db.learnedRules).get();
    return [
      for (final r in rows)
        LearnedRule(pattern: r.pattern, categoryId: r.categoryId),
    ];
  }

  @override
  Future<void> replaceOpenItems(List<ReconciliationItem> items) =>
      _db.transaction(() async {
        await (_db.delete(
          _db.reconciliationItems,
        )..where((i) => i.status.equals('open'))).go();
        for (final item in items) {
          await _db
              .into(_db.reconciliationItems)
              .insertOnConflictUpdate(_toRow(item));
        }
      });

  ReconciliationItemsCompanion _toRow(ReconciliationItem item) {
    final key = Value(_key(item));
    const open = Value('open');
    return switch (item) {
      // No dedicated columns: the account in `bankId`, the two balances in
      // cents (`bank,app`) in `candidateIds`.
      BalanceGapItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('gap'),
        bankId: Value(item.accountId),
        candidateIds: Value(
          '${item.bankBalance.cents},${item.appBalance.cents}',
        ),
        status: open,
      ),
    };
  }

  @override
  Stream<List<ReconciliationItem>> watchOpenItems() {
    final query = _db.select(_db.reconciliationItems)
      ..where((i) => i.status.equals('open'));
    return query.watch().map((rows) => [for (final row in rows) ?_toItem(row)]);
  }

  ReconciliationItem? _toItem(ReconciliationItemRow row) {
    if (row.kind != 'gap') return null;
    final cents = (row.candidateIds ?? '').split(',').map(int.tryParse);
    if (row.bankId == null || cents.length != 2 || cents.contains(null)) {
      return null;
    }
    return BalanceGapItem(
      accountId: row.bankId!,
      bankBalance: Money(cents.first!),
      appBalance: Money(cents.last!),
    );
  }

  @override
  Future<void> closeItem(ReconciliationItem item, String decision) =>
      (_db.update(
        _db.reconciliationItems,
      )..where((i) => i.key.equals(_key(item)))).write(
        ReconciliationItemsCompanion(
          status: const Value('resolved'),
          decision: Value(decision),
        ),
      );
}
