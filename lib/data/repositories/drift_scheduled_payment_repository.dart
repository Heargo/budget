import 'package:drift/drift.dart';

import '../../domain/model/scheduled_payment.dart';
import '../../domain/model/transaction.dart';
import '../../domain/money.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../domain/scheduled_payment_repository.dart';
import '../db/database.dart';
import 'drift_transaction_repository.dart';

class DriftScheduledPaymentRepository implements ScheduledPaymentRepository {
  DriftScheduledPaymentRepository(this._db);

  final AppDatabase _db;

  SimpleSelectStatement<$ScheduledPaymentsTable, ScheduledPaymentRow> _query(
    String? accountId,
  ) => _db.select(_db.scheduledPayments)
    ..where(
      (p) => accountId == null
          ? const Constant(true)
          : p.accountId.equals(accountId),
    )
    ..orderBy([(p) => OrderingTerm.asc(p.id)]);

  @override
  Stream<List<ScheduledPayment>> watchAll({String? accountId}) =>
      _query(accountId).watch().map((rows) => rows.map(_toDomain).toList());

  @override
  Future<List<ScheduledPayment>> getAll({String? accountId}) async =>
      (await _query(accountId).get()).map(_toDomain).toList();

  @override
  Future<void> upsert(ScheduledPayment p) {
    final end = p.recurrence.end;
    return _db
        .into(_db.scheduledPayments)
        .insertOnConflictUpdate(
          ScheduledPaymentsCompanion.insert(
            id: p.id,
            accountId: p.accountId,
            amount: p.amount.cents,
            categoryId: Value(p.categoryId),
            label: p.label,
            kind: p.kind.name,
            startDate: p.materializedThrough == null
                ? p.recurrence.start
                : (p.originalNextDue ?? p.recurrence.start),
            anchorDate: Value(
              p.materializedThrough == null ? null : p.recurrence.start,
            ),
            materializedThrough: Value(p.materializedThrough),
            intervalN: p.recurrence.interval.n,
            intervalUnit: p.recurrence.interval.unit.name,
            endKind: switch (end) {
              NeverEnd() => 'never',
              UntilEnd() => 'until',
              CountEnd() => 'count',
            },
            endUntil: Value(end is UntilEnd ? end.date : null),
            endCount: Value(end is CountEnd ? end.n : null),
            toAccountId: Value(p.toAccountId),
            active: Value(p.active),
            shiftFrom: Value(p.shift?.from),
            shiftTo: Value(p.shift?.to),
            personId: Value(p.personId),
          ),
        );
  }

  @override
  Future<void> materialize(
    ScheduledPayment payment,
    List<Transaction> transactions,
    DateTime through,
  ) => _db.transaction(() async {
    final repository = DriftTransactionRepository(_db);
    for (final t in transactions) {
      await repository.add(t);
    }
    await upsert(payment.copyWith(materializedThrough: through));
  });

  @override
  Future<void> delete(String id) =>
      (_db.delete(_db.scheduledPayments)..where((p) => p.id.equals(id))).go();

  ScheduledPayment _toDomain(ScheduledPaymentRow r) => ScheduledPayment(
    id: r.id,
    accountId: r.accountId,
    amount: Money(r.amount),
    categoryId: r.categoryId,
    label: r.label,
    kind: ScheduledPaymentKind.values.byName(r.kind),
    toAccountId: r.toAccountId,
    materializedThrough: r.materializedThrough,
    active: r.active,
    personId: r.personId,
    shift: r.shiftFrom == null || r.shiftTo == null
        ? null
        : (from: r.shiftFrom!, to: r.shiftTo!),
    recurrence: Recurrence(
      start: r.anchorDate ?? r.startDate,
      interval: Interval(
        r.intervalN,
        IntervalUnit.values.byName(r.intervalUnit),
      ),
      end: switch (r.endKind) {
        'until' => RecurrenceEnd.until(r.endUntil!),
        'count' => RecurrenceEnd.count(r.endCount!),
        _ => const RecurrenceEnd.never(),
      },
    ),
  );
}
