/// Which accounts a forecast covers; usable as a provider family key.
class AccountFilter {
  const AccountFilter.all() : accountId = null;
  const AccountFilter.account(String id) : accountId = id;

  /// Null for all accounts.
  final String? accountId;

  bool matches(String id) => accountId == null || accountId == id;

  @override
  bool operator ==(Object other) =>
      other is AccountFilter && other.accountId == accountId;

  @override
  int get hashCode => accountId.hashCode;
}
