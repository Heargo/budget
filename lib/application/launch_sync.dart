import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/log_entry.dart';
import '../domain/secret_store.dart';
import 'app_log.dart';
import 'providers.dart';
import 'scheduled.dart';
import 'settings.dart';
import 'sync.dart';

/// A launch syncs when the last sync is at least this old.
const launchSyncInterval = Duration(hours: 24);

/// Whether the launch sync is talking to the bank right now.
class LaunchSyncStatus {
  bool running = false;
}

final launchSyncStatusProvider = Provider<LaunchSyncStatus>(
  (ref) => LaunchSyncStatus(),
);

/// Syncs with the bank when the app starts: after the due scheduled payments
/// are materialized, if the launch sync is on, bank access is configured and
/// the last sync is missing or at least 24 h old. Null when nothing ran,
/// including a refused authentication or a failure: never blocks the app.
final launchSyncProvider = FutureProvider<SyncResult?>((ref) async {
  await ref.read(launchMaterializationProvider.future);
  final log = ref.read(appLogProvider);
  Future<SyncResult?> skip(String why) async {
    await log.info(LogCategory.sync, 'Sync on launch skipped: $why');
    return null;
  }

  if (!await ref.read(syncOnLaunchProvider.future)) {
    return skip('option is off');
  }
  final id = await ref.read(secretStoreProvider).read(SecretKeys.applicationId);
  if (id == null || id.isEmpty) return skip('bank access not configured');
  final last = await ref.read(bankSyncRepositoryProvider).lastSync();
  final now = ref.read(clockProvider).now();
  if (last != null && now.difference(last) < launchSyncInterval) {
    return skip('last sync is recent');
  }
  final status = ref.read(launchSyncStatusProvider)..running = true;
  try {
    final result = await ref.read(runSyncProvider)();
    await log.info(
      LogCategory.sync,
      'Sync on launch done: imported ${result.imported}',
    );
    return result;
  } on Exception catch (e) {
    await log.warning(
      LogCategory.sync,
      'Sync on launch failed: ${describeError(e)}',
    );
    return null;
  } finally {
    status.running = false;
  }
});
