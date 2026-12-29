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

/// A transfer leg cannot move to the account holding its other leg.
final class TransferLegConflict extends BudgetError {
  const TransferLegConflict(this.id);

  final String id;

  @override
  String toString() => 'TransferLegConflict($id)';
}

/// What a backup reference points at.
enum BackupEntity { account, category }

/// A backup file that cannot be restored.
sealed class BackupError extends BudgetError {
  const BackupError();
}

/// Not a JSON file, or not a budget backup.
final class NotABackup extends BackupError {
  const NotABackup();
}

/// The `version` field is missing or not a positive integer.
final class UnreadableVersion extends BackupError {
  const UnreadableVersion();
}

/// The file was written by a newer version of the app.
final class NewerVersion extends BackupError {
  const NewerVersion();
}

/// A field of [section] (the [index]th entry, from 1) is missing or invalid.
final class InvalidField extends BackupError {
  const InvalidField(this.section, this.index, this.field);

  final String section;
  final int? index;
  final String field;
}

/// Two entries of [section] share the same [id].
final class DuplicateId extends BackupError {
  const DuplicateId(this.section, this.id);

  final String section;
  final String id;
}

/// An entry points at a [what] with this [id] that the file does not hold.
final class MissingReference extends BackupError {
  const MissingReference(this.what, this.id);

  final BackupEntity what;
  final String id;
}

/// A transfer that does not have exactly two legs.
final class IncompleteTransfer extends BackupError {
  const IncompleteTransfer(this.transferId);

  final String transferId;
}

/// A date that is not `AAAA-MM-JJ`.
final class InvalidDate extends BackupError {
  const InvalidDate(this.value);

  final String value;
}

/// The user refused or cancelled the authentication.
final class AuthDenied extends BudgetError {
  const AuthDenied();

  @override
  String toString() => 'AuthDenied()';
}

/// The Keystore invalidated the key (e.g. new fingerprint enrolled).
final class KeyInvalidated extends BudgetError {
  const KeyInvalidated();

  @override
  String toString() => 'KeyInvalidated()';
}

/// The backup passphrase is wrong (or the backup was altered).
final class WrongPassphrase extends BudgetError {
  const WrongPassphrase();

  @override
  String toString() => 'WrongPassphrase()';
}

/// The file is not a banking key backup nor an unencrypted RSA private key.
final class InvalidKeyFile extends BudgetError {
  const InvalidKeyFile();

  @override
  String toString() => 'InvalidKeyFile()';
}

/// The bank session or the JWT was refused (HTTP 401): consent must be renewed.
final class BankAuthExpired extends BudgetError {
  const BankAuthExpired();

  @override
  String toString() => 'BankAuthExpired()';
}

/// The bank API throttled the request (HTTP 429).
final class BankRateLimited extends BudgetError {
  const BankRateLimited();

  @override
  String toString() => 'BankRateLimited()';
}

/// The bank API failed (5xx, unexpected status) or cannot be reached.
final class BankUnavailable extends BudgetError {
  const BankUnavailable();

  @override
  String toString() => 'BankUnavailable()';
}

/// The key or the application id is missing: bank access is not set up.
final class BankNotConfigured extends BudgetError {
  const BankNotConfigured();

  @override
  String toString() => 'BankNotConfigured()';
}

/// The consent came back with another `state` than the one sent.
final class BankStateMismatch extends BudgetError {
  const BankStateMismatch();

  @override
  String toString() => 'BankStateMismatch()';
}

/// The automatic backup folder is gone or no longer accessible.
final class BackupFolderNotFound extends BudgetError {
  const BackupFolderNotFound();

  @override
  String toString() => 'BackupFolderNotFound()';
}

/// The type name of [error], safe to journal (stable in obfuscated builds).
String budgetErrorName(BudgetError error) => switch (error) {
  AuthDenied() => 'AuthDenied',
  KeyInvalidated() => 'KeyInvalidated',
  WrongPassphrase() => 'WrongPassphrase',
  InvalidKeyFile() => 'InvalidKeyFile',
  BankAuthExpired() => 'BankAuthExpired',
  BankRateLimited() => 'BankRateLimited',
  BankUnavailable() => 'BankUnavailable',
  BankNotConfigured() => 'BankNotConfigured',
  BankStateMismatch() => 'BankStateMismatch',
  BackupFolderNotFound() => 'BackupFolderNotFound',
  _ => 'BudgetError',
};

/// Linking two movements of different amounts without asking to correct it.
final class AmountMismatch extends BudgetError {
  const AmountMismatch(this.bankReference);

  final String bankReference;

  @override
  String toString() => 'AmountMismatch($bankReference)';
}

/// The bank transaction already carries an operation.
final class BankAlreadyLinked extends BudgetError {
  const BankAlreadyLinked(this.bankReference);

  final String bankReference;

  @override
  String toString() => 'BankAlreadyLinked($bankReference)';
}

/// A new due date outside the allowed bounds of a shift.
final class ShiftOutOfRange extends BudgetError {
  const ShiftOutOfRange(this.date);

  final DateTime date;

  @override
  String toString() => 'ShiftOutOfRange($date)';
}

/// The amount and date of a transfer whose other account is on the other
/// phone can only be changed there.
final class LockedTransfer extends BudgetError {
  const LockedTransfer(this.id);

  final String id;

  @override
  String toString() => 'LockedTransfer($id)';
}

/// A shared account stays a joint account.
final class SharedAccountLocked extends BudgetError {
  const SharedAccountLocked(this.id);

  final String id;

  @override
  String toString() => 'SharedAccountLocked($id)';
}

/// The account cannot be shared, or one already is.
final class SharingRefused extends BudgetError {
  const SharingRefused();

  @override
  String toString() => 'SharingRefused()';
}
