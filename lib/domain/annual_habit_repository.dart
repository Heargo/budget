abstract interface class AnnualHabitRepository {
  /// Habit keys switched off by the user.
  Stream<Set<String>> watchDisabled();

  Future<void> setEnabled(String key, {required bool enabled});
}
