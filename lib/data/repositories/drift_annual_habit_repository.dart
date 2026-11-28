import 'package:drift/drift.dart';

import '../../domain/annual_habit_repository.dart';
import '../db/database.dart';

class DriftAnnualHabitRepository implements AnnualHabitRepository {
  DriftAnnualHabitRepository(this._db);

  final AppDatabase _db;

  SimpleSelectStatement<$AnnualHabitsTable, AnnualHabitRow> _in(String state) =>
      _db.select(_db.annualHabits)..where((h) => h.state.equals(state));

  @override
  Stream<Set<String>> watchDisabled() =>
      _in(habitDisabled).watch().map((rows) => {for (final r in rows) r.key});

  @override
  Future<Set<String>> disabled() async => {
    for (final r in await _in(habitDisabled).get()) r.key,
  };

  @override
  Stream<Set<String>> watchDeleted() =>
      _in(habitDeleted).watch().map((rows) => {for (final r in rows) r.key});

  @override
  Future<Set<String>> deleted() async => {
    for (final r in await _in(habitDeleted).get()) r.key,
  };

  Future<void> _set(String key, String state) => _db
      .into(_db.annualHabits)
      .insertOnConflictUpdate(
        AnnualHabitsCompanion.insert(key: key, state: state),
      );

  @override
  Future<void> setEnabled(String key, {required bool enabled}) =>
      _set(key, enabled ? habitEnabled : habitDisabled);

  @override
  Future<void> delete(String key) => _set(key, habitDeleted);

  @override
  Future<void> restore(String key) => _set(key, habitEnabled);
}
