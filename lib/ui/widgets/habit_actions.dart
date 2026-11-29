import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../l10n/app_localizations.dart';
import 'app_toast.dart';

/// Asks to delete a yearly habit, deletes it on yes, then offers to undo from
/// a toast that puts the habit back in its [wasEnabled] state.
///
/// Always answers false to a [Dismissible]: the row leaves when the list
/// updates, not before.
Future<bool> deleteHabitWithUndo(
  BuildContext context,
  WidgetRef ref, {
  required String habitKey,
  required bool wasEnabled,
}) async {
  final l10n = AppLocalizations.of(context);
  final repo = ref.read(annualHabitRepositoryProvider);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.habitDeleteTitle),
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
  if (confirmed != true) return false;
  await repo.delete(habitKey);
  if (!context.mounted) return false;
  showAppToast(
    context,
    l10n.habitDeleted,
    actionLabel: l10n.habitUndo,
    onAction: () => repo.setEnabled(habitKey, enabled: wasEnabled),
  );
  return false;
}
