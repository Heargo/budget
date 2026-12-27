import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

const syncOnLaunchSettingKey = 'syncOnLaunch';
const biometricLockSettingKey = 'biometricLock';

/// The raw stored value of a setting, following the database.
final _settingProvider = StreamProvider.autoDispose.family<String?, String>(
  (ref, key) => ref.watch(settingsRepositoryProvider).watch(key),
);

/// A boolean setting persisted in `settings`; [defaultValue] until set.
class BoolSettingNotifier extends AsyncNotifier<bool> {
  BoolSettingNotifier(this._key, {required bool defaultValue})
    : _default = defaultValue;

  final String _key;
  final bool _default;

  /// Follows the stored value; synchronous once the database stream has
  /// emitted (so a rebuild never shows a loading state).
  @override
  FutureOr<bool> build() {
    final raw = ref.watch(_settingProvider(_key));
    if (raw.hasValue) return _parse(raw.value);
    return ref.read(settingsRepositoryProvider).get(_key).then(_parse);
  }

  bool _parse(String? stored) => stored == null ? _default : stored == 'true';

  Future<void> set(bool value) async {
    await ref.read(settingsRepositoryProvider).set(_key, '$value');
    state = AsyncData(value);
  }
}

/// Sync when the app starts (on by default).
final syncOnLaunchProvider = AsyncNotifierProvider<BoolSettingNotifier, bool>(
  () => BoolSettingNotifier(syncOnLaunchSettingKey, defaultValue: true),
);

/// Biometric lock (off by default). Not offered in the settings: no lock
/// screen reads it yet.
final biometricLockProvider = AsyncNotifierProvider<BoolSettingNotifier, bool>(
  () => BoolSettingNotifier(biometricLockSettingKey, defaultValue: false),
);
