abstract interface class SettingsRepository {
  Stream<String?> watch(String key);
  Future<void> set(String key, String value);
}
