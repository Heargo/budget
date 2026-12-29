import 'package:drift/drift.dart';

import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../../domain/transaction_repository.dart';
import '../db/database.dart';

class DriftTransactionRepository implements TransactionRepository {
  DriftTransactionRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Transaction>> watchAll({
    DateTime? from,
    DateTime? to,
    String? accountId,
  }) {
    final query = _db.select(_db.transactions)
      ..where((t) {
        Expression<bool> cond = const Constant(true);
        if (from != null) cond &= t.date.isBiggerOrEqualValue(from);
        if (to != null) cond &= t.date.isSmallerThanValue(to);
        if (accountId != null) cond &= t.accountId.equals(accountId);
        return cond;
      })
      ..orderBy([
        (t) => OrderingTerm.desc(t.date),
        // Same day: the most recently added first (SQLite's implicit rowid grows
        // with each insert; the table has no creation timestamp).
        (t) => OrderingTerm.desc(const CustomExpression<int>('rowid')),
      ]);
    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Stream<Money> watchExpenseTotal({
    required DateTime from,
    required DateTime to,
    String? accountId,
  }) {
    final sum = _db.transactions.amount.sum();
    final query = _db.selectOnly(_db.transactions)
      ..addColumns([sum])
      ..where(
        _db.transactions.amount.isSmallerThanValue(0) &
            _db.transactions.transferId.isNull() &
            _db.transactions.date.isBiggerOrEqualValue(from) &
            _db.transactions.date.isSmallerThanValue(to) &
            (accountId == null
                ? const Constant(true)
                : _db.transactions.accountId.equals(accountId)),
      );
    return query.watchSingle().map((row) => Money(-(row.read(sum) ?? 0)));
  }

  @override
  Future<void> add(Transaction t) =>
      _db.into(_db.transactions).insert(_toCompanion(t));

  @override
  Future<void> addTransfer({
    required String transferId,
    required String fromTransactionId,
    required String toTransactionId,
    required String fromAccountId,
    required String toAccountId,
    required Money amount,
    required DateTime date,
    required String label,
    String? scheduledPaymentId,
    String? personId,
  }) => _db.transaction(() async {
    await add(
      Transaction(
        id: fromTransactionId,
        accountId: fromAccountId,
        date: date,
        amount: -amount,
        label: label,
        source: TransactionSource.manual,
        transferId: transferId,
        scheduledPaymentId: scheduledPaymentId,
        personId: personId,
      ),
    );
    await add(
      Transaction(
        id: toTransactionId,
        accountId: toAccountId,
        date: date,
        amount: amount,
        label: label,
        source: TransactionSource.manual,
        transferId: transferId,
        scheduledPaymentId: scheduledPaymentId,
        personId: personId,
      ),
    );
  });

  @override
  Future<Transaction?> getById(String id) async {
    final row = await (_db.select(
      _db.transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<bool> hasCategory(String categoryId) async {
    final row =
        await (_db.select(_db.transactions)
              ..where((t) => t.categoryId.equals(categoryId))
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  @override
  Future<List<Transaction>> getByTransferId(String transferId) async {
    final rows = await (_db.select(
      _db.transactions,
    )..where((t) => t.transferId.equals(transferId))).get();
    return rows.map(_toDomain).toList();
  }

  @override
  Future<void> update(Transaction t) => (_db.update(
    _db.transactions,
  )..where((r) => r.id.equals(t.id))).write(_toCompanion(t));

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.transactions)..where((t) => t.id.equals(id))).go();

  @override
  Future<T> inTransaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  TransactionsCompanion _toCompanion(Transaction t) =>
      TransactionsCompanion.insert(
        id: t.id,
        accountId: t.accountId,
        date: t.date,
        amount: t.amount.cents,
        categoryId: Value(t.categoryId),
        label: t.label,
        source: t.source.name,
        transferId: Value(t.transferId),
        scheduledPaymentId: Value(t.scheduledPaymentId),
        bankReference: Value(t.bankReference),
        personId: Value(t.personId),
      );

  Transaction _toDomain(TransactionRow r) => Transaction(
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
    personId: r.personId,
  );
}
