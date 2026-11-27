import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/backup.dart';
import '../../../application/categories.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';

const _previewLines = 12;

/// "Exporter une sauvegarde": file name, counts, preview, save button.
Future<void> showExportBackupSheet(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final message = AppLocalizations.of(context).backupSaved;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ExportBackupSheet(
      onSaved: () => messenger.showSnackBar(SnackBar(content: Text(message))),
    ),
  );
}

class _ExportBackupSheet extends ConsumerWidget {
  const _ExportBackupSheet({required this.onSaved});

  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final export = ref.watch(backupExportProvider).value;
    final data = export?.data;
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
    final preview = export == null
        ? ''
        : export.json.split('\n').take(_previewLines).join('\n');

    return BottomSheetScaffold(
      title: l10n.backupExportTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              export?.fileName ?? '',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: p.ink,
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
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                preview,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: p.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.backupNoSecrets,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const Key('backup.save'),
                onPressed: export == null
                    ? null
                    : () async {
                        final saved = await saveBackup(
                          ref.read(useCaseRefProvider),
                          export,
                        );
                        if (!saved || !context.mounted) return;
                        Navigator.of(context).pop();
                        onSaved();
                      },
                child: Text(l10n.backupSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
