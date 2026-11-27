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

/// A bank-sourced transaction's amount or date cannot be changed.
final class FixedByBank extends BudgetError {
  const FixedByBank(this.id);

  final String id;

  @override
  String toString() => 'FixedByBank($id)';
}

/// No transaction has the requested id.
final class TransactionNotFound extends BudgetError {
  const TransactionNotFound(this.id);

  final String id;

  @override
  String toString() => 'TransactionNotFound($id)';
}
