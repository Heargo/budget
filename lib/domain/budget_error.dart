/// Typed failures of the application's use cases.
sealed class BudgetError implements Exception {
  const BudgetError();
}

/// No account has the requested id.
final class AccountNotFound extends BudgetError {
  const AccountNotFound(this.id);

  final String id;

  @override
  String toString() => 'AccountNotFound($id)';
}
