import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/settings_repository.dart';
import 'entry.dart';
import 'providers.dart';

/// The stored default account id (may designate a missing account).
final storedDefaultAccountIdProvider = StreamProvider<String?>(
  (ref) => ref.watch(settingsRepositoryProvider).watchDefaultAccountId(),
);

/// The stored "home opened on" choice.
final homeAccountFilterSettingProvider = StreamProvider<HomeAccountFilter>(
  (ref) => ref.watch(settingsRepositoryProvider).watchHomeAccountFilter(),
);

/// The effective default account: the setting when it designates an existing
/// account, else the first account; null while accounts are loading or none.
final defaultAccountIdProvider = Provider.autoDispose<String?>((ref) {
  final accounts = ref.watch(accountsProvider).value;
  if (accounts == null || accounts.isEmpty) return null;
  final stored = ref.watch(storedDefaultAccountIdProvider).value;
  for (final a in accounts) {
    if (a.id == stored) return a.id;
  }
  return accounts.first.id;
});
