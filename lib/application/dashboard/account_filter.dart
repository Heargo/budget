import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/forecast/account_filter.dart';
import '../../domain/settings_repository.dart';
import '../default_account.dart';

/// The account filter shared by the dashboard and the statistics. It starts
/// from the "Accueil ouvert sur" setting; a later choice is kept.
final accountFilterProvider =
    NotifierProvider<AccountFilterNotifier, AccountFilter>(
      AccountFilterNotifier.new,
    );

class AccountFilterNotifier extends Notifier<AccountFilter> {
  bool _settled = false;

  @override
  AccountFilter build() {
    _settled = false;
    ref.listen(defaultAccountIdProvider, (_, _) => _apply());
    ref.listen(homeAccountFilterSettingProvider, (_, _) => _apply());
    ref.listen(storedDefaultAccountIdProvider, (_, _) => _apply());
    final initial = _initial();
    _settled = initial != null;
    return initial ?? const AccountFilter.all();
  }

  /// Null until the settings and accounts are loaded.
  AccountFilter? _initial() {
    final setting = ref.read(homeAccountFilterSettingProvider).value;
    if (setting == null) return null;
    if (!ref.read(storedDefaultAccountIdProvider).hasValue) return null;
    if (setting == HomeAccountFilter.all) return const AccountFilter.all();
    final id = ref.read(defaultAccountIdProvider);
    return id == null ? null : AccountFilter.account(id);
  }

  void _apply() {
    if (_settled) return;
    final initial = _initial();
    if (initial == null) return;
    _settled = true;
    state = initial;
  }

  void select(AccountFilter filter) {
    _settled = true;
    state = filter;
  }
}
