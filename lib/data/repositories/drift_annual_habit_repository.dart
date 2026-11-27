import '../../domain/annual_habit_repository.dart';
import '../db/database.dart';

class DriftAnnualHabitRepository implements AnnualHabitRepository {
  DriftAnnualHabitRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<Set<String>> watchDisabled() =>
      (_db.select(_db.annualHabits)..where((h) => h.enabled.equals(false)))
          .watch()
          .map((rows) => {for (final r in rows) r.key});

  @override
  Future<Set<String>> disabled() async {
    final rows = await (_db.select(
      _db.annualHabits,
    )..where((h) => h.enabled.equals(false))).get();
    return {for (final r in rows) r.key};
  }

  @override
  Future<void> setEnabled(String key, {required bool enabled}) => _db
      .into(_db.annualHabits)
      .insertOnConflictUpdate(
        AnnualHabitsCompanion.insert(key: key, enabled: enabled),
      );
}
