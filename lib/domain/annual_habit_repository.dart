abstract interface class AnnualHabitRepository {
  /// Habit keys switched off by the user (not the deleted ones).
  Stream<Set<String>> watchDisabled();

  /// Habit keys switched off by the user, as stored right now.
  Future<Set<String>> disabled();

  /// Habit keys deleted by the user.
  Stream<Set<String>> watchDeleted();

  /// Habit keys deleted by the user, as stored right now.
  Future<Set<String>> deleted();

  Future<void> setEnabled(String key, {required bool enabled});

  /// Deletes the habit: it leaves the lists and no longer counts.
  Future<void> delete(String key);

  /// Brings a deleted habit back, enabled.
  Future<void> restore(String key);
}
