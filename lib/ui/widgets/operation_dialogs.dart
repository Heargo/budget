import 'package:material_ui/material_ui.dart';

import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';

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

/// Asks to confirm an action, under a [badge] pill (« Écart de montant »,
/// « Ajustement de solde », « Liée à la banque »…). Cancel keeps its label.
Future<bool> confirmWithBadge(
  BuildContext context, {
  required String badge,
  required String title,
  required String message,
  required String confirmLabel,
  Widget? summary,
  bool danger = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final p = context.palette;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: p.a3,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              badge,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(title),
        ],
      ),
      content: summary == null
          ? Text(message)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [summary, const SizedBox(height: 12), Text(message)],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: danger
              ? TextButton.styleFrom(foregroundColor: p.danger)
              : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return confirmed == true;
}
