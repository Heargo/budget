import 'package:budget/application/providers.dart';
import 'package:budget/application/settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  test('the sync and biometric switches are read back identically by a '
      'second container on the same database', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    ProviderContainer newContainer() {
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = newContainer();
    await first.read(dailySyncProvider.future);
    await first.read(syncOnLaunchProvider.future);
    await first.read(biometricLockProvider.future);
    await first.read(dailySyncProvider.notifier).set(true);
    await first.read(syncOnLaunchProvider.notifier).set(false);
    await first.read(biometricLockProvider.notifier).set(true);
    first.dispose();

    final second = newContainer();
    expect(await second.read(dailySyncProvider.future), isTrue);
    expect(await second.read(syncOnLaunchProvider.future), isFalse);
    expect(await second.read(biometricLockProvider.future), isTrue);
  });

  test('switching a setting back off is persisted too', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    ProviderContainer newContainer() {
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(c.dispose);
      return c;
    }

    final first = newContainer();
    await first.read(biometricLockProvider.future);
    await first.read(biometricLockProvider.notifier).set(true);
    await first.read(biometricLockProvider.notifier).set(false);
    first.dispose();

    expect(await newContainer().read(biometricLockProvider.future), isFalse);
  });
}
