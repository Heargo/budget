import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/backup.dart';
import '../../../application/categories.dart';
import '../../../application/entry.dart';
import '../../../application/sharing.dart';
import '../../../domain/budget_error.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/joint_labels.dart';

/// "Restaurer une sauvegarde": picks a file, summarises it, warns, restores.
Future<void> showRestoreBackupSheet(BuildContext context) {
  final navigator = Navigator.of(context);
  final message = AppLocalizations.of(context).backupRestored;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RestoreBackupSheet(
      onRestored: () {
        navigator.popUntil((route) => route.isFirst);
        if (context.mounted) showAppToast(context, message);
      },
    ),
  );
}

String _message(AppLocalizations l10n, BackupError e) => switch (e) {
  NotABackup() => l10n.backupErrorNotABackup,
  UnreadableVersion() => l10n.backupErrorUnreadable,
  NewerVersion() => l10n.backupErrorNewer,
  InvalidField(:final section, :final field) => l10n.backupErrorInvalid(
    field,
    section,
  ),
  DuplicateId(:final section, :final id) => l10n.backupErrorDup(id, section),
  MissingReference(what: BackupEntity.account, :final id) =>
    l10n.backupErrorMissingAccount(id),
  MissingReference(what: BackupEntity.category, :final id) =>
    l10n.backupErrorMissingCategory(id),
  IncompleteTransfer(:final transferId) => l10n.backupErrorTransfer(transferId),
  InvalidDate(:final value) => l10n.backupErrorDate(value),
};

class _RestoreBackupSheet extends ConsumerStatefulWidget {
  const _RestoreBackupSheet({required this.onRestored});

  final VoidCallback onRestored;

  @override
  ConsumerState<_RestoreBackupSheet> createState() =>
      _RestoreBackupSheetState();
}

class _RestoreBackupSheetState extends ConsumerState<_RestoreBackupSheet> {
  String? _failure;
  bool _busy = false;

  Future<void> _restore(RestorePreview preview) async {
    setState(() => _busy = true);
    try {
      await restoreBackup(ref.read(useCaseRefProvider), preview.data);
    } on BackupError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = _message(AppLocalizations.of(context), e);
        });
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onRestored();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    ref.listen(restorePreviewProvider, (_, next) {
      if (next.hasValue && next.value == null) Navigator.of(context).pop();
    });
    final preview = ref.watch(restorePreviewProvider);
    final sharedId = ref.watch(sharingStateProvider).value?.accountId;
    final sharedAccount = ref
        .watch(accountsProvider)
        .value
        ?.where((a) => a.id == sharedId)
        .firstOrNull;
    final data = preview.value?.data;
    final error =
        _failure ??
        (preview.hasError
            ? switch (preview.error) {
                final BackupError e => _message(l10n, e),
                _ => l10n.backupRestoreUnreadable,
              }
            : null);
    final exported = data == null ? null : DateTime.tryParse(data.exportedAt);
    final counts = <(String, String, int)>[
      ('accounts', l10n.backupCountAccounts, data?.accounts.length ?? 0),
      ('categories', l10n.backupCountCategories, data?.categories.length ?? 0),
      (
        'transactions',
        l10n.backupCountTransactions,
        data?.transactions.length ?? 0,
      ),
      (
        'scheduledPayments',
        l10n.backupCountScheduled,
        data?.scheduledPayments.length ?? 0,
      ),
      ('rules', l10n.backupCountRules, data?.learnedRules.length ?? 0),
    ];

    return BottomSheetScaffold(
      title: l10n.backupRestoreTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (error != null)
              Container(
                key: const Key('backup.restore.error'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  error,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              )
            else if (data != null) ...[
              KeyedSubtree(
                key: const Key('backup.restore.exportedAt'),
                child: Text(
                  l10n.backupRestoreExportedAt(
                    exported == null
                        ? data.exportedAt
                        : DateFormat.yMMMd(locale).format(exported),
                  ),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final (name, label, count) in counts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    key: Key('backup.count.$name'),
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(fontSize: 14, color: p.ink),
                        ),
                      ),
                      Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.a3,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: p.ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.backupRestoreWarning(
                          preview.value?.currentOperations ?? 0,
                        ),
                        style: TextStyle(fontSize: 14, color: p.ink),
                      ),
                    ),
                  ],
                ),
              ),
              if (sharedId != null) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.backupRestoreSharing(
                    otherPersonName(l10n, sharedAccount),
                  ),
                  key: const Key('backup.restore.sharing'),
                  style: TextStyle(fontSize: 13, color: p.ink),
                ),
              ],
            ] else
              const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      key: const Key('backup.restore.cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancelButton),
                    ),
                  ),
                ),
                if (error == null && data != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        key: const Key('backup.restore.confirm'),
                        onPressed: _busy
                            ? null
                            : () => _restore(preview.requireValue!),
                        child: Text(l10n.backupRestoreAction),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
