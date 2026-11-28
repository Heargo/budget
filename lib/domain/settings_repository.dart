/// Which account filter the home and the statistics open on.
enum HomeAccountFilter { all, defaultAccount }

abstract interface class SettingsRepository {
  Future<String?> get(String key);
  Stream<String?> watch(String key);
  Future<void> set(String key, String value);

  /// The chosen default account id; null until chosen.
  Stream<String?> watchDefaultAccountId();
  Future<void> setDefaultAccountId(String? id);

  /// Home filter at launch; [HomeAccountFilter.all] until chosen.
  Stream<HomeAccountFilter> watchHomeAccountFilter();
  Future<void> setHomeAccountFilter(HomeAccountFilter filter);
}
