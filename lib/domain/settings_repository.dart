abstract interface class SettingsRepository {
  Future<String?> get(String key);
  Stream<String?> watch(String key);
  Future<void> set(String key, String value);
}
