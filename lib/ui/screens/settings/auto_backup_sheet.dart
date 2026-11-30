import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/auto_backup.dart';
import '../../../application/categories.dart' show useCaseRefProvider;
import '../../../application/providers.dart';
import '../../../domain/backup/auto_backup.dart';
import '../../../domain/backup_destination.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/segmented_toggle.dart';
import 'auto_backup_text.dart';

/// "Sauvegarde automatique": frequency, folder, last backup, back up now.
Future<void> showAutoBackupSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AutoBackupSheet(),
    );

class _AutoBackupSheet extends ConsumerWidget {
  const _AutoBackupSheet();

  /// The chosen folder; null when cancelled or when the picker failed (a
  /// warning toast says so).
  Future<BackupFolder?> _pick(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    try {
      return await ref.read(backupDestinationProvider).pickFolder();
    } on PlatformException {
      if (context.mounted) {
        showAppToast(
          context,
          l10n.autoBackupFailed(autoBackupReasonText(l10n, null)),
          kind: AppToastKind.warning,
        );
      }
      return null;
    }
  }

  Future<void> _chooseFolder(BuildContext context, WidgetRef ref) async {
    final folder = await _pick(context, ref);
    if (folder == null) return;
    await ref.read(autoBackupSettingsProvider.notifier).setFolder(folder);
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    AutoBackupSettings settings,
    AutoBackupFrequency frequency,
  ) async {
    final notifier = ref.read(autoBackupSettingsProvider.notifier);
    if (frequency != AutoBackupFrequency.off && settings.folder == null) {
      final folder = await _pick(context, ref);
      if (folder == null) return;
      await notifier.setFolder(folder);
    }
    await notifier.setFrequency(frequency);
  }

  Future<void> _backUpNow(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final result = await backupNow(ref.read(useCaseRefProvider));
    if (!context.mounted) return;
    switch (result) {
      case AutoBackupResult.written:
        showAppToast(context, l10n.autoBackupDone);
      case AutoBackupResult.failed:
        final settings = await ref.read(autoBackupSettingsProvider.future);
        if (!context.mounted) return;
        showAppToast(
          context,
          l10n.autoBackupFailed(
            autoBackupReasonText(l10n, settings.lastFailureReason),
          ),
          kind: AppToastKind.warning,
        );
      case AutoBackupResult.skipped:
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final settings =
        ref.watch(autoBackupSettingsProvider).value ??
        const AutoBackupSettings();
    final now = ref.read(clockProvider).now();
    const frequencies = AutoBackupFrequency.values;
    final lastSuccess = settings.lastSuccess;
    final lastFailure = settings.lastFailure;
    final failed =
        lastFailure != null &&
        (lastSuccess == null || lastFailure.isAfter(lastSuccess));
    final lastText = failed
        ? l10n.autoBackupLastFailure(
            autoBackupReasonText(l10n, settings.lastFailureReason),
          )
        : lastSuccess == null
        ? l10n.autoBackupNever
        : autoBackupLastText(l10n, lastSuccess, now, locale);

    return BottomSheetScaffold(
      title: l10n.settingsAutoBackup,
      child: SingleChildScrollView(
        child: Column(
          key: const Key('autoBackup.sheet'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SegmentedToggle(
              labels: [
                for (final f in frequencies) autoBackupFrequencyLabel(l10n, f),
              ],
              selected: frequencies.indexOf(settings.frequency),
              onSelect: (i) => _select(context, ref, settings, frequencies[i]),
            ),
            const SizedBox(height: 16),
            InkWell(
              key: const Key('autoBackup.folder'),
              onTap: () => _chooseFolder(context, ref),
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  children: [
                    Icon(Icons.folder_rounded, color: p.ink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.autoBackupDestination,
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                          Text(
                            settings.folder?.name ??
                                l10n.autoBackupChooseFolder,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              key: const Key('autoBackup.last'),
              children: [
                Expanded(
                  child: Text(
                    lastText,
                    style: TextStyle(
                      fontSize: 14,
                      color: failed ? p.danger : p.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const Key('autoBackup.now'),
                onPressed: settings.folder == null
                    ? null
                    : () => _backUpNow(context, ref),
                child: Text(l10n.autoBackupNow),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.autoBackupNotice,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
