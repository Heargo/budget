import 'package:budget/application/auto_backup.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/backup/auto_backup.dart';
import 'package:budget/domain/backup_destination.dart';
import 'package:budget/domain/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fake_backup_destination.dart';
import 'pump_app.dart';

/// Stores the auto-backup settings in [db], the way the settings sheet would.
Future<void> configureAutoBackup(
  AppDatabase db, {
  AutoBackupFrequency frequency = AutoBackupFrequency.daily,
  BackupFolder? folder = testBackupFolder,
  DateTime? lastSuccess,
}) async {
  final c = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(testNow)),
    ],
  );
  await c.read(autoBackupSettingsProvider.future);
  final notifier = c.read(autoBackupSettingsProvider.notifier);
  if (folder != null) await notifier.setFolder(folder);
  await notifier.setFrequency(frequency);
  if (lastSuccess != null) await notifier.recordSuccess(lastSuccess);
  c.dispose();
}
