import 'package:material_ui/material_ui.dart';

import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../l10n/app_localizations.dart';

/// Whether the bank has validated [t]: deleting or changing it needs care.
bool isBankValidated(Transaction t) =>
    t.source == TransactionSource.bank || t.source == TransactionSource.matched;

/// Asks to delete [t]; a bank-validated one comes with a warning.
Future<bool> confirmDeleteOperation(BuildContext context, Transaction t) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.deleteConfirmTitle),
      content: isBankValidated(t) ? Text(l10n.deleteBankWarning) : null,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.deleteButton),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Asks to delete a scheduled payment (the transactions it created stay).
Future<bool> confirmDeleteScheduled(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.scheduledDeleteTitle),
      content: Text(l10n.scheduledDeleteMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.deleteButton),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Asks to unlock the amount and date of a bank-validated operation.
Future<bool> confirmEditAnyway(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.editAnywayTitle),
      content: Text(l10n.editAnywayBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.editAnywayButton),
        ),
      ],
    ),
  );
  return confirmed == true;
}
