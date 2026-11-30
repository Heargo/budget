import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/backup/auto_backup.dart';
import '../domain/backup/backup_codec.dart';
import '../domain/backup_destination.dart';
import '../domain/log_entry.dart';
import 'app_log.dart';
import 'backup.dart';
import 'categories.dart' show useCaseRefProvider;
import 'launch_sync.dart';
import 'providers.dart';
import 'scheduled.dart' show launchMaterializationProvider;

/// Settings keys; the folder and failure keys never leave the device.
const autoBackupFrequencyKey = 'autoBackup.frequency';
const autoBackupFolderUriKey = 'autoBackup.folderUri';
const autoBackupFolderNameKey = 'autoBackup.folderName';
const autoBackupLastSuccessKey = 'autoBackup.lastSuccess';
const autoBackupLastFailureKey = 'autoBackup.lastFailure';
const autoBackupLastFailureReasonKey = 'autoBackup.lastFailureReason';
const autoBackupFailuresKey = 'autoBackup.consecutiveFailures';

/// Settings keys left out of the backup file (specific to this device).
const autoBackupDeviceKeys = {
  autoBackupFolderUriKey,
  autoBackupFolderNameKey,
  autoBackupLastFailureKey,
  autoBackupLastFailureReasonKey,
  autoBackupFailuresKey,
};

/// The automatic backup settings and what happened last.
class AutoBackupSettings {
  const AutoBackupSettings({
    this.frequency = AutoBackupFrequency.off,
    this.folder,
    this.lastSuccess,
    this.lastFailure,
    this.lastFailureReason,
    this.consecutiveFailures = 0,
  });

  final AutoBackupFrequency frequency;
  final BackupFolder? folder;
  final DateTime? lastSuccess;
  final DateTime? lastFailure;

  /// Type name of the last error.
  final String? lastFailureReason;
  final int consecutiveFailures;
}

class AutoBackupSettingsNotifier extends AsyncNotifier<AutoBackupSettings> {
  @override
  Future<AutoBackupSettings> build() async {
    final repo = ref.read(settingsRepositoryProvider);
    final frequency = await repo.get(autoBackupFrequencyKey);
    final uri = await repo.get(autoBackupFolderUriKey);
    final name = await repo.get(autoBackupFolderNameKey);
    final success = await repo.get(autoBackupLastSuccessKey);
    final failure = await repo.get(autoBackupLastFailureKey);
    final reason = await repo.get(autoBackupLastFailureReasonKey);
    final failures = await repo.get(autoBackupFailuresKey);
    return AutoBackupSettings(
      frequency: AutoBackupFrequency.values.firstWhere(
        (f) => f.name == frequency,
        orElse: () => AutoBackupFrequency.off,
      ),
      folder: uri == null ? null : BackupFolder(uri: uri, name: name ?? uri),
      lastSuccess: success == null ? null : DateTime.tryParse(success),
      lastFailure: failure == null ? null : DateTime.tryParse(failure),
      lastFailureReason: reason == null || reason.isEmpty ? null : reason,
      consecutiveFailures: int.tryParse(failures ?? '') ?? 0,
    );
  }

  Future<void> setFolder(BackupFolder folder) async {
    final current = await future;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.set(autoBackupFolderUriKey, folder.uri);
    await repo.set(autoBackupFolderNameKey, folder.name);
    state = AsyncData(
      AutoBackupSettings(
        frequency: current.frequency,
        folder: folder,
        lastSuccess: current.lastSuccess,
        lastFailure: current.lastFailure,
        lastFailureReason: current.lastFailureReason,
        consecutiveFailures: current.consecutiveFailures,
      ),
    );
  }

  Future<void> setFrequency(AutoBackupFrequency frequency) async {
    final current = await future;
    await ref
        .read(settingsRepositoryProvider)
        .set(autoBackupFrequencyKey, frequency.name);
    state = AsyncData(
      AutoBackupSettings(
        frequency: frequency,
        folder: current.folder,
        lastSuccess: current.lastSuccess,
        lastFailure: current.lastFailure,
        lastFailureReason: current.lastFailureReason,
        consecutiveFailures: current.consecutiveFailures,
      ),
    );
  }

  /// Stores a success at [at] and forgets the failures.
  Future<void> recordSuccess(DateTime at) async {
    final current = await future;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.set(autoBackupLastSuccessKey, at.toIso8601String());
    await repo.set(autoBackupFailuresKey, '0');
    await repo.set(autoBackupLastFailureKey, '');
    await repo.set(autoBackupLastFailureReasonKey, '');
    state = AsyncData(
      AutoBackupSettings(
        frequency: current.frequency,
        folder: current.folder,
        lastSuccess: at,
      ),
    );
  }

  /// Stores a failure at [at]; the last success stays.
  Future<void> recordFailure(DateTime at, String reason) async {
    final current = await future;
    final count = current.consecutiveFailures + 1;
    final repo = ref.read(settingsRepositoryProvider);
    await repo.set(autoBackupLastFailureKey, at.toIso8601String());
    await repo.set(autoBackupLastFailureReasonKey, reason);
    await repo.set(autoBackupFailuresKey, '$count');
    state = AsyncData(
      AutoBackupSettings(
        frequency: current.frequency,
        folder: current.folder,
        lastSuccess: current.lastSuccess,
        lastFailure: at,
        lastFailureReason: reason,
        consecutiveFailures: count,
      ),
    );
  }
}

final autoBackupSettingsProvider =
    AsyncNotifierProvider<AutoBackupSettingsNotifier, AutoBackupSettings>(
      AutoBackupSettingsNotifier.new,
    );

enum AutoBackupResult { skipped, written, failed }

class _Running {
  bool value = false;
}

final _runningProvider = Provider<_Running>((ref) => _Running());

/// Backs up when one is due; never throws. [AutoBackupResult.skipped] when
/// nothing is due, no folder is chosen or a backup is already running.
Future<AutoBackupResult> runAutoBackup(Ref ref) => _run(ref, force: false);

/// Backs up now, due or not, as long as a folder is chosen.
Future<AutoBackupResult> backupNow(Ref ref) => _run(ref, force: true);

Future<AutoBackupResult> _run(Ref ref, {required bool force}) async {
  final running = ref.read(_runningProvider);
  if (running.value) return AutoBackupResult.skipped;
  running.value = true;
  try {
    final settings = await ref.read(autoBackupSettingsProvider.future);
    final folder = settings.folder;
    if (folder == null) return AutoBackupResult.skipped;
    final now = ref.read(clockProvider).now();
    if (!force &&
        !isAutoBackupDue(
          frequency: settings.frequency,
          lastSuccess: settings.lastSuccess,
          today: now,
        )) {
      return AutoBackupResult.skipped;
    }
    final notifier = ref.read(autoBackupSettingsProvider.notifier);
    final destination = ref.read(backupDestinationProvider);
    try {
      final data = await exportBackup(ref);
      await destination.write(
        folder,
        name: autoBackupFileName(now),
        bytes: utf8.encode(BackupCodec.encode(data)),
      );
      await _prune(ref, destination, folder);
      await notifier.recordSuccess(now);
      return AutoBackupResult.written;
    } catch (e) {
      final reason = describeError(e);
      await ref
          .read(appLogProvider)
          .warning(LogCategory.app, 'Auto backup failed: $reason');
      await notifier.recordFailure(now, reason);
      return AutoBackupResult.failed;
    }
  } finally {
    running.value = false;
  }
}

/// Keeps the newest automatic backups; a failure here does not undo the
/// backup just written.
Future<void> _prune(
  Ref ref,
  BackupDestination destination,
  BackupFolder folder,
) async {
  try {
    final names = await destination.listAutoBackups(folder);
    for (final name in backupFilesToDelete(names)) {
      await destination.delete(folder, name);
    }
  } on Exception catch (e) {
    await ref
        .read(appLogProvider)
        .warning(
          LogCategory.app,
          'Auto backup cleanup failed: ${describeError(e)}',
        );
  }
}

/// Runs the automatic backup once the first screen is up: after the due
/// scheduled payments are materialized and, when the launch sync is talking
/// to the bank, after it. Never throws.
///
/// The sync is not awaited when it has not started: its decision reads the
/// secret store, which must not delay the backup.
final launchAutoBackupProvider = FutureProvider<AutoBackupResult>((ref) async {
  try {
    await ref.read(launchMaterializationProvider.future);
    if (ref.read(launchSyncStatusProvider).running) {
      await ref.read(launchSyncProvider.future);
    }
  } on Object {
    // A failing sync must not prevent the backup.
  }
  return runAutoBackup(ref.read(useCaseRefProvider));
});
