import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/sharing/sharing_repository.dart';
import '../db/database.dart';

class DriftSharingRepository implements SharingRepository {
  DriftSharingRepository(this._db);

  final AppDatabase _db;

  @override
  Future<Share?> read() async {
    final row = await _db.select(_db.shares).getSingleOrNull();
    return row == null
        ? null
        : Share(
            accountId: row.accountId,
            data: jsonDecode(row.data) as Map<String, Object?>,
          );
  }

  @override
  Future<void> write(Share share) => _db.transaction(() async {
    await _db.delete(_db.shares).go();
    await _db
        .into(_db.shares)
        .insert(
          SharesCompanion.insert(
            accountId: share.accountId,
            data: jsonEncode(share.data),
          ),
        );
  });

  @override
  Future<void> clear() => _db.transaction(() async {
    await _db.delete(_db.shares).go();
    await forgetTouched();
  });

  @override
  Future<void> dateTouched(DateTime at) => _db.customStatement(
    'UPDATE share_touches SET at = ? WHERE at IS NULL',
    [at.toIso8601String()],
  );

  @override
  Future<Map<String, String>> touched() async => {
    for (final row in await _db.select(_db.shareTouches).get())
      row.record: ?row.at,
  };

  @override
  Future<void> forgetTouched() => _db.delete(_db.shareTouches).go();

  @override
  Stream<void> get changes => _db.tableUpdates(
    TableUpdateQuery.onAllTables([
      _db.shares,
      _db.accounts,
      _db.transactions,
      _db.scheduledPayments,
    ]),
  );

  @override
  Future<void> renameOperation(String from, String to) =>
      (_db.update(_db.transactions)..where((t) => t.id.equals(from))).write(
        TransactionsCompanion(id: Value(to)),
      );

  @override
  Future<void> relabelPersons(Map<String, String> persons) async {
    if (persons.isEmpty) return;
    final cases = List.filled(persons.length, 'WHEN ? THEN ?').join(' ');
    final marks = List.filled(persons.length, '?').join(', ');
    final variables = [
      for (final e in persons.entries) ...[
        Variable<String>(e.key),
        Variable<String>(e.value),
      ],
      for (final from in persons.keys) Variable<String>(from),
    ];
    for (final table in <TableInfo<Table, Object?>>[
      _db.transactions,
      _db.scheduledPayments,
    ]) {
      await _db.customUpdate(
        'UPDATE ${table.actualTableName} '
        'SET person_id = CASE person_id $cases END '
        'WHERE person_id IN ($marks)',
        variables: variables,
        updates: {table},
      );
    }
  }

  @override
  Future<T> inTransaction<T>(Future<T> Function() action) =>
      _db.transaction(action);
}
