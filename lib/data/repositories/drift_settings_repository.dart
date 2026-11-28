import '../../domain/settings_repository.dart';
import '../db/database.dart';

const defaultAccountIdKey = 'defaultAccountId';
const homeAccountFilterKey = 'homeAccountFilter';

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<String?> get(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  @override
  Stream<String?> watch(String key) =>
      (_db.select(_db.settings)..where((s) => s.key.equals(key)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  @override
  Future<void> set(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  @override
  Stream<String?> watchDefaultAccountId() => watch(defaultAccountIdKey);

  @override
  Future<void> setDefaultAccountId(String? id) async {
    if (id == null) {
      await (_db.delete(
        _db.settings,
      )..where((s) => s.key.equals(defaultAccountIdKey))).go();
    } else {
      await set(defaultAccountIdKey, id);
    }
  }

  @override
  Stream<HomeAccountFilter> watchHomeAccountFilter() =>
      watch(homeAccountFilterKey).map(
        (v) => v == 'default'
            ? HomeAccountFilter.defaultAccount
            : HomeAccountFilter.all,
      );

  @override
  Future<void> setHomeAccountFilter(HomeAccountFilter filter) => set(
    homeAccountFilterKey,
    filter == HomeAccountFilter.defaultAccount ? 'default' : 'all',
  );
}
