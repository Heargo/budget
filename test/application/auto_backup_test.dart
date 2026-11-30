import 'dart:convert';

import 'package:budget/application/auto_backup.dart';
import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/backup/auto_backup.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_backup_destination.dart';
import '../helpers/log_helpers.dart';
import '../helpers/pump_app.dart';

const _todayFile = 'budget-auto-2026-11-27.json';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late FakeBackupDestination fake;

  setUp(() async {
    db = await demoDatabase();
    fake = FakeBackupDestination();
  });
  tearDown(() => db.close());

  ProviderContainer containerOn(AppDatabase database, {DateTime? now}) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(FixedClock(now ?? testNow)),
        backupDestinationProvider.overrideWithValue(fake),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// A container with the folder chosen and [frequency] on.
  Future<ProviderContainer> configured({
    AutoBackupFrequency frequency = AutoBackupFrequency.daily,
    DateTime? lastSuccess,
    DateTime? now,
  }) async {
    final c = containerOn(db, now: now);
    await c.read(autoBackupSettingsProvider.future);
    final notifier = c.read(autoBackupSettingsProvider.notifier);
    await notifier.setFolder(testBackupFolder);
    await notifier.setFrequency(frequency);
    if (lastSuccess != null) await notifier.recordSuccess(lastSuccess);
    return c;
  }

  Future<String> exported(ProviderContainer c) async =>
      BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider)));

  test('off by default: nothing is written', () async {
    final c = containerOn(db);

    final result = await runAutoBackup(c.read(useCaseRefProvider));

    expect(result, AutoBackupResult.skipped);
    expect(fake.writes, isEmpty);
    final settings = await c.read(autoBackupSettingsProvider.future);
    expect(settings.frequency, AutoBackupFrequency.off);
    expect(settings.folder, isNull);
    expect(settings.lastSuccess, isNull);
    expect(settings.consecutiveFailures, 0);
  });

  test('a frequency without a folder writes nothing', () async {
    final c = containerOn(db);
    await c.read(autoBackupSettingsProvider.future);
    await c
        .read(autoBackupSettingsProvider.notifier)
        .setFrequency(AutoBackupFrequency.daily);

    final result = await runAutoBackup(c.read(useCaseRefProvider));

    expect(result, AutoBackupResult.skipped);
    expect(fake.writes, isEmpty);
  });

  test('daily and due: writes budget-auto-2026-11-27.json with the content '
      'of exportBackup and records the success', () async {
    final c = await configured();
    final expected = await exported(c);

    final result = await runAutoBackup(c.read(useCaseRefProvider));

    expect(result, AutoBackupResult.written);
    expect(fake.writes, [_todayFile]);
    expect(utf8.decode(fake.files[_todayFile]!), expected);
    final settings = await c.read(autoBackupSettingsProvider.future);
    expect(settings.lastSuccess, testNow);
    expect(settings.consecutiveFailures, 0);
    expect(settings.lastFailure, isNull);
  });

  test('a second launch the same day writes nothing', () async {
    final c = await configured();

    await runAutoBackup(c.read(useCaseRefProvider));
    final second = await runAutoBackup(c.read(useCaseRefProvider));

    expect(second, AutoBackupResult.skipped);
    expect(fake.writes, [_todayFile]);
  });

  test('weekly with a success 6 days ago writes nothing; 7 days ago it '
      'does', () async {
    final recent = await configured(
      frequency: AutoBackupFrequency.weekly,
      lastSuccess: DateTime(2026, 11, 21, 8),
    );
    await runAutoBackup(recent.read(useCaseRefProvider));
    expect(fake.writes, isEmpty);

    final old = await configured(
      frequency: AutoBackupFrequency.weekly,
      lastSuccess: DateTime(2026, 11, 20, 8),
    );
    await runAutoBackup(old.read(useCaseRefProvider));
    expect(fake.writes, [_todayFile]);
  });

  test('"Back up now" rewrites the file of the day even when nothing is '
      'due', () async {
    final c = await configured();
    await runAutoBackup(c.read(useCaseRefProvider));

    final result = await backupNow(c.read(useCaseRefProvider));

    expect(result, AutoBackupResult.written);
    expect(fake.writes, [_todayFile, _todayFile]);
    expect(fake.files.keys, [_todayFile]);
  });

  test('"Back up now" works with the frequency off, once a folder is '
      'chosen', () async {
    final c = await configured(frequency: AutoBackupFrequency.off);

    final result = await backupNow(c.read(useCaseRefProvider));

    expect(result, AutoBackupResult.written);
    expect(fake.writes, [_todayFile]);
  });

  test('retention: 12 automatic backups leave the 10 newest; the manual '
      'export and notes.txt are never touched', () async {
    for (var d = 1; d <= 11; d++) {
      fake.files['budget-auto-2026-11-${d.toString().padLeft(2, '0')}.json'] = [
        d,
      ];
    }
    fake.files['budget-2026-11-20.json'] = [1];
    fake.files['notes.txt'] = [2];
    final c = await configured();

    await runAutoBackup(c.read(useCaseRefProvider));

    expect(
      fake.deleted,
      unorderedEquals([
        'budget-auto-2026-11-01.json',
        'budget-auto-2026-11-02.json',
      ]),
    );
    expect(fake.files.keys, contains('budget-2026-11-20.json'));
    expect(fake.files.keys, contains('notes.txt'));
    expect(fake.files.keys, contains(_todayFile));
    expect(
      fake.files.keys.where((n) => n.startsWith('budget-auto-')),
      hasLength(10),
    );
  });

  group('a write failure', () {
    test('keeps the last success, records the failure and its reason, '
        'journals it', () async {
      final previous = DateTime(2026, 11, 20, 8);
      final c = await configured(lastSuccess: previous);
      fake.writeError = const BackupFolderNotFound();

      final result = await runAutoBackup(c.read(useCaseRefProvider));

      expect(result, AutoBackupResult.failed);
      expect(fake.files, isEmpty);
      final settings = await c.read(autoBackupSettingsProvider.future);
      expect(settings.lastSuccess, previous);
      expect(settings.lastFailure, testNow);
      expect(settings.lastFailureReason, 'BackupFolderNotFound');
      expect(settings.consecutiveFailures, 1);
      final entries = await journal(c);
      expect(
        entries.where(
          (e) =>
              e.level == LogLevel.warning &&
              e.message.contains('Auto backup failed'),
        ),
        hasLength(1),
      );
    });

    test('the failures in a row are counted; the next success resets '
        'them', () async {
      final c = await configured();
      fake.writeError = const BackupFolderNotFound();

      await runAutoBackup(c.read(useCaseRefProvider));
      await runAutoBackup(c.read(useCaseRefProvider));
      expect(
        (await c.read(autoBackupSettingsProvider.future)).consecutiveFailures,
        2,
      );

      fake.writeError = null;
      final result = await runAutoBackup(c.read(useCaseRefProvider));

      expect(result, AutoBackupResult.written);
      final settings = await c.read(autoBackupSettingsProvider.future);
      expect(settings.consecutiveFailures, 0);
      expect(settings.lastSuccess, testNow);
    });

    test('the next launch tries again', () async {
      final first = await configured();
      fake.writeError = const BackupFolderNotFound();
      expect(
        await first.read(launchAutoBackupProvider.future),
        AutoBackupResult.failed,
      );
      expect(fake.files, isEmpty);

      fake.writeError = null;
      final second = containerOn(db);

      expect(
        await second.read(launchAutoBackupProvider.future),
        AutoBackupResult.written,
      );
      expect(fake.files.keys, [_todayFile]);
    });
  });

  test('never two at the same time: a launch during a running backup '
      'does nothing', () async {
    final c = await configured();
    fake.block();

    final first = runAutoBackup(c.read(useCaseRefProvider));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final second = await runAutoBackup(c.read(useCaseRefProvider));
    fake.release();

    expect(second, AutoBackupResult.skipped);
    expect(await first, AutoBackupResult.written);
    expect(fake.writes, [_todayFile]);
  });

  group('settings', () {
    test('survive a restart', () async {
      final c = await configured(
        frequency: AutoBackupFrequency.weekly,
        lastSuccess: DateTime(2026, 11, 22, 8, 12),
      );
      await c.read(autoBackupSettingsProvider.future);

      final restarted = containerOn(db);
      final settings = await restarted.read(autoBackupSettingsProvider.future);

      expect(settings.frequency, AutoBackupFrequency.weekly);
      expect(settings.folder?.uri, testBackupFolder.uri);
      expect(settings.folder?.name, 'Documents/Budget');
      expect(settings.lastSuccess, DateTime(2026, 11, 22, 8, 12));
    });

    test('the backup file keeps the frequency and the last success but '
        'never the folder URI', () async {
      final c = await configured(
        frequency: AutoBackupFrequency.weekly,
        lastSuccess: DateTime(2026, 11, 22, 8, 12),
      );
      final json = await exported(c);
      expect(json, isNot(contains(testBackupFolder.uri)));

      final other = await demoDatabase();
      addTearDown(other.close);
      final target = containerOn(other);
      await restoreBackup(
        target.read(useCaseRefProvider),
        BackupCodec.decode(json),
      );
      final settings = await target.read(autoBackupSettingsProvider.future);

      expect(settings.frequency, AutoBackupFrequency.weekly);
      expect(settings.lastSuccess, DateTime(2026, 11, 22, 8, 12));
      expect(settings.folder, isNull);
    });
  });
}
