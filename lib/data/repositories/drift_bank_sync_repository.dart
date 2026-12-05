import 'package:drift/drift.dart';

import '../../domain/bank_sync_repository.dart';
import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import '../db/database.dart';

const _lastSyncKey = 'lastSync';

String _bankId(BankTransaction b) => '${b.accountId}|${b.reference}';

String _key(ReconciliationItem item) => switch (item) {
  NewTransactionItem() => 'new:${_bankId(item.bank)}',
  AmountMismatchItem() => 'mismatch:${_bankId(item.bank)}',
  LabelToLinkItem() => 'link:${_bankId(item.bank)}',
  InternalTransferItem() => 'transfer:${_bankId(item.outgoing)}',
  MissingEntryItem() => 'missing:${item.manual.id}',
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
      if (known != null) continue;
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
  Future<void> addRule(LearnedRule rule) => _db
      .into(_db.learnedRules)
      .insertOnConflictUpdate(
        LearnedRuleRow(pattern: rule.pattern, categoryId: rule.categoryId),
      );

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
      NewTransactionItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('new'),
        bankId: Value(_bankId(item.bank)),
        suggestedCategoryId: Value(item.suggestedCategoryId),
        status: open,
      ),
      AmountMismatchItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('mismatch'),
        bankId: Value(_bankId(item.bank)),
        manualId: Value(item.manual.id),
        status: open,
      ),
      LabelToLinkItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('link'),
        bankId: Value(_bankId(item.bank)),
        candidateIds: Value(item.candidates.map((c) => c.id).join(',')),
        status: open,
      ),
      InternalTransferItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('transfer'),
        bankId: Value(_bankId(item.outgoing)),
        bankId2: Value(_bankId(item.incoming)),
        status: open,
      ),
      MissingEntryItem() => ReconciliationItemsCompanion(
        key: key,
        kind: const Value('missing'),
        manualId: Value(item.manual.id),
        status: open,
      ),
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
    return query.watch().asyncMap((rows) async {
      final items = <ReconciliationItem>[];
      for (final row in rows) {
        final item = await _toItem(row);
        if (item != null) items.add(item);
      }
      return items;
    });
  }

  Future<BankTransaction?> _bankById(String? id) async {
    if (id == null) return null;
    final row = await (_db.select(
      _db.bankTransactions,
    )..where((b) => b.id.equals(id))).getSingleOrNull();
    return row == null ? null : _bank(row);
  }

  Future<Transaction?> _entryById(String? id) async {
    if (id == null) return null;
    final r = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (r == null) return null;
    return Transaction(
      id: r.id,
      accountId: r.accountId,
      date: r.date,
      amount: Money(r.amount),
      categoryId: r.categoryId,
      label: r.label,
      source: TransactionSource.values.byName(r.source),
      transferId: r.transferId,
      scheduledPaymentId: r.scheduledPaymentId,
      bankReference: r.bankReference,
    );
  }

  Future<ReconciliationItem?> _toItem(ReconciliationItemRow row) async {
    final bank = await _bankById(row.bankId);
    final manual = await _entryById(row.manualId);
    switch (row.kind) {
      case 'new':
        if (bank == null) return null;
        return NewTransactionItem(
          bank: bank,
          suggestedCategoryId: row.suggestedCategoryId,
        );
      case 'mismatch':
        if (bank == null || manual == null) return null;
        return AmountMismatchItem(bank: bank, manual: manual);
      case 'link':
        if (bank == null) return null;
        final candidates = <Transaction>[];
        for (final id in (row.candidateIds ?? '').split(',')) {
          final c = await _entryById(id);
          if (c != null) candidates.add(c);
        }
        if (candidates.isEmpty) return null;
        return LabelToLinkItem(bank: bank, candidates: candidates);
      case 'transfer':
        final incoming = await _bankById(row.bankId2);
        if (bank == null || incoming == null) return null;
        return InternalTransferItem(outgoing: bank, incoming: incoming);
      case 'missing':
        if (manual == null) return null;
        return MissingEntryItem(manual: manual);
      case 'gap':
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
    return null;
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

  @override
  Future<Set<String>> paidInCashEntryIds() async {
    final rows =
        await (_db.select(_db.reconciliationItems)..where(
              (i) => i.kind.equals('missing') & i.decision.equals('paidInCash'),
            ))
            .get();
    return {for (final r in rows) ?r.manualId};
  }
}
