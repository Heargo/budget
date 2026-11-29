import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/application/default_account.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_settings_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/settings_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/pump_app.dart';

Future<void> _pause() =>
    Future<void>.delayed(const Duration(milliseconds: 100));

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;

  setUp(() async {
    db = await demoDatabase();
  });
  tearDown(() => db.close());

  ProviderContainer newContainer([AppDatabase? database]) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database ?? db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// The effective default account id, once the streams have emitted.
  Future<String?> effectiveDefault(ProviderContainer c) async {
    c.listen(defaultAccountIdProvider, (_, _) {});
    await _pause();
    return c.read(defaultAccountIdProvider);
  }

  Future<AccountFilter> launchFilter(ProviderContainer c) async {
    c.listen(defaultAccountIdProvider, (_, _) {});
    c.listen(accountFilterProvider, (_, _) {});
    await _pause();
    return c.read(accountFilterProvider);
  }

  group('SettingsRepository', () {
    test('the install defaults: no default account, home on all', () async {
      final settings = DriftSettingsRepository(db);

      expect(await settings.watchDefaultAccountId().first, isNull);
      expect(
        await settings.watchHomeAccountFilter().first,
        HomeAccountFilter.all,
      );
    });

    test('both settings are written and read back by a second '
        'repository on the same database', () async {
      await DriftSettingsRepository(db).setDefaultAccountId('acc-joint');
      await DriftSettingsRepository(db)
          .setHomeAccountFilter(HomeAccountFilter.defaultAccount);

      final second = DriftSettingsRepository(db);
      expect(await second.watchDefaultAccountId().first, 'acc-joint');
      expect(
        await second.watchHomeAccountFilter().first,
        HomeAccountFilter.defaultAccount,
      );
    });

    test('the stored values are "acc-joint" and "default"', () async {
      final settings = DriftSettingsRepository(db);
      await settings.setDefaultAccountId('acc-joint');
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);

      expect(await settings.get('defaultAccountId'), 'acc-joint');
      expect(await settings.get('homeAccountFilter'), 'default');
    });

    test('the streams emit again after a write', () async {
      final settings = DriftSettingsRepository(db);
      final seen = <String?>[];
      final sub = settings.watchDefaultAccountId().listen(seen.add);
      addTearDown(sub.cancel);
      await _pause();

      await settings.setDefaultAccountId('acc-savings');
      await _pause();

      expect(seen.last, 'acc-savings');
    });
  });

  group('effective default account', () {
    test('without setting it is the first active account', () async {
      final c = newContainer();
      expect(await effectiveDefault(c), DemoData.currentAccountId);
    });

    test('the setting wins when it designates an existing account', () async {
      await DriftSettingsRepository(db)
          .setDefaultAccountId(DemoData.jointAccountId);

      expect(await effectiveDefault(newContainer()), DemoData.jointAccountId);
    });

    test('an unknown account id falls back to the first active account '
        'without error', () async {
      await DriftSettingsRepository(db).setDefaultAccountId('acc-ghost');

      expect(await effectiveDefault(newContainer()), DemoData.currentAccountId);
    });

    test('the setting survives a restart (new container, same '
        'database)', () async {
      final first = newContainer();
      await first
          .read(settingsRepositoryProvider)
          .setDefaultAccountId(DemoData.savingsAccountId);
      first.dispose();

      expect(await effectiveDefault(newContainer()), DemoData.savingsAccountId);
    });
  });

  group('account filter at launch', () {
    test('"all" (the default) launches on Tous les comptes', () async {
      await DriftSettingsRepository(db)
          .setDefaultAccountId(DemoData.jointAccountId);

      expect(await launchFilter(newContainer()), const AccountFilter.all());
    });

    test('"default" launches filtered on the default account', () async {
      final settings = DriftSettingsRepository(db);
      await settings.setDefaultAccountId(DemoData.jointAccountId);
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);

      expect(
        await launchFilter(newContainer()),
        const AccountFilter.account(DemoData.jointAccountId),
      );
    });

    test('"default" without a chosen account launches on the first active '
        'account', () async {
      await DriftSettingsRepository(db)
          .setHomeAccountFilter(HomeAccountFilter.defaultAccount);

      expect(
        await launchFilter(newContainer()),
        const AccountFilter.account(DemoData.currentAccountId),
      );
    });

    test('selecting another filter afterwards sticks', () async {
      final settings = DriftSettingsRepository(db);
      await settings.setDefaultAccountId(DemoData.jointAccountId);
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);
      final c = newContainer();
      await launchFilter(c);

      c
          .read(accountFilterProvider.notifier)
          .select(const AccountFilter.account(DemoData.savingsAccountId));
      await _pause();

      expect(
        c.read(accountFilterProvider),
        const AccountFilter.account(DemoData.savingsAccountId),
      );
    });
  });

  group('backup', () {
    test('the export contains both settings', () async {
      final settings = DriftSettingsRepository(db);
      await settings.setDefaultAccountId(DemoData.jointAccountId);
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);
      final c = newContainer();

      final data = await exportBackup(c.read(useCaseRefProvider));

      expect(data.settings['defaultAccountId'], 'acc-joint');
      expect(data.settings['homeAccountFilter'], 'default');
    });

    test('a restored backup brings both settings back', () async {
      final json = editedBackupJson((j) {
        j['settings'] = {
          'defaultAccountId': 'acc-joint',
          'homeAccountFilter': 'default',
        };
      });
      final empty = await demoDatabase();
      addTearDown(empty.close);
      final c = newContainer(empty);

      await restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(json));

      expect(await effectiveDefault(c), DemoData.jointAccountId);
      expect(
        await launchFilter(newContainer(empty)),
        const AccountFilter.account(DemoData.jointAccountId),
      );
    });

    test('a backup without the settings leaves the defaults', () async {
      final c = newContainer();
      await restoreBackup(
        c.read(useCaseRefProvider),
        BackupCodec.decode(backupV1Json()),
      );

      expect(await effectiveDefault(c), DemoData.currentAccountId);
      expect(await launchFilter(c), const AccountFilter.all());
    });
  });
}
