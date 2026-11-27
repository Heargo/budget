abstract interface class AnnualHabitRepository {
  /// Habit keys switched off by the user.
  Stream<Set<String>> watchDisabled();

  /// Habit keys switched off by the user, as stored right now.
  Future<Set<String>> disabled();

  Future<void> setEnabled(String key, {required bool enabled});
}
