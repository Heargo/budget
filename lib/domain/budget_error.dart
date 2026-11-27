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

/// The type of a category that has operations cannot be changed.
final class CategoryTypeLocked extends BudgetError {
  const CategoryTypeLocked(this.id);

  final String id;

  @override
  String toString() => 'CategoryTypeLocked($id)';
}

/// No category has the requested id.
final class CategoryNotFound extends BudgetError {
  const CategoryNotFound(this.id);

  final String id;

  @override
  String toString() => 'CategoryNotFound($id)';
}
