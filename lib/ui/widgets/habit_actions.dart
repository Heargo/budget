import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/providers.dart';
import '../../l10n/app_localizations.dart';

/// Asks to delete a yearly habit, deletes it on yes, then offers to undo from
/// a snack bar that puts the habit back in its [wasEnabled] state.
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
  final messenger = ScaffoldMessenger.of(context);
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
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.habitDeleted),
        action: SnackBarAction(
          label: l10n.habitUndo,
          onPressed: () => repo.setEnabled(habitKey, enabled: wasEnabled),
        ),
      ),
    );
  return false;
}
