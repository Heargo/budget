import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/forecast/account_filter.dart';

/// The account filter shared by the dashboard (and later the statistics).
final accountFilterProvider =
    NotifierProvider<AccountFilterNotifier, AccountFilter>(
      AccountFilterNotifier.new,
    );

class AccountFilterNotifier extends Notifier<AccountFilter> {
  @override
  AccountFilter build() => const AccountFilter.all();

  void select(AccountFilter filter) => state = filter;
}
