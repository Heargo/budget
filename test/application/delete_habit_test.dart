import 'dart:convert';

import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/pump_app.dart';

const _blackFriday = 'cat:cat-misc@11';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  final containers = <ProviderContainer>[];

  ProviderContainer newContainer([AppDatabase? database]) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database ?? db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    containers.add(c);
    return c;
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
  });

  tearDown(() async {
    for (final c in containers) {
      c.dispose();
    }
    containers.clear();
    await db.close();
  });

  Future<void> deleteBlackFriday() =>
      newContainer().read(annualHabitRepositoryProvider).delete(_blackFriday);

  test('a deleted habit leaves the list of habits and the Season tab, '
      'the other four stay', () async {
    await deleteBlackFriday();

    final c = newContainer();
    final habits = await c.read(annualHabitsProvider.future);
    expect(habits.map((h) => h.habit.key), isNot(contains(_blackFriday)));
    expect(habits, hasLength(4));
    final season = await c.read(
      seasonProvider(const AccountFilter.all()).future,
    );
    expect(
      season.habits.map((h) => h.habit.key),
      isNot(contains(_blackFriday)),
    );
    expect(season.habits, hasLength(4));
  });

  test('the month forecast no longer counts the deleted habit and its past '
      'spending is variable again, like a disabled habit', () async {
    final before = await newContainer().read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(before.habitsPart.cents, 12000);
    expect(before.total.cents, 232088);

    await deleteBlackFriday();

    final after = await newContainer().read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(after.habitsPart.cents, 0);
    // 232 088 - 12 000 (habit) + (11 621 - 10 411) (variable part, raised by
    // the two past Black Friday operations): same as disabling it.
    expect(after.total.cents, 221298);
  });

  test('the seasonal coefficient of November rises because the past Black '
      'Friday spending is variable again', () async {
    final before = await newContainer().read(
      seasonProvider(const AccountFilter.all()).future,
    );
    // Mean of the yearly ratios: 945/982,25 (2024), 935/972,75 (2025) and
    // 1 152,57/1 082,96 (2026).
    expect(before.coefficients[10], closeTo(0.9958, 0.001));

    await deleteBlackFriday();

    final after = await newContainer().read(
      seasonProvider(const AccountFilter.all()).future,
    );
    // 115 and 125 EUR join November 2024 and 2025: 1 060/991,83 (2024),
    // 1 060/983,17 (2025), 2026 unchanged.
    expect(after.coefficients[10], closeTo(1.0704, 0.002));
  });

  test('recomputing in a new container on the same history does not bring '
      'the deleted habit back', () async {
    await deleteBlackFriday();

    for (var i = 0; i < 2; i++) {
      final habits = await newContainer().read(annualHabitsProvider.future);
      expect(habits.map((h) => h.habit.key), isNot(contains(_blackFriday)));
    }
  });

  test('restoring a deleted habit brings it back enabled, counted in the '
      'forecast again', () async {
    await deleteBlackFriday();
    await newContainer()
        .read(annualHabitRepositoryProvider)
        .restore(_blackFriday);

    final c = newContainer();
    final habits = await c.read(annualHabitsProvider.future);
    final bf = habits.firstWhere((h) => h.habit.key == _blackFriday);
    expect(bf.enabled, isTrue);
    final f = await c.read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(f.total.cents, 232088);
  });

  group('backup', () {
    Future<Map<String, dynamic>> exported(ProviderContainer c) async =>
        jsonDecode(
          BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider))),
        ) as Map<String, dynamic>;

    test('the export carries the state of each habit', () async {
      final repo = newContainer().read(annualHabitRepositoryProvider);
      await repo.delete(_blackFriday);
      await repo.setEnabled('cat:cat-misc@1', enabled: false);

      final json = await exported(newContainer());

      expect(json['annualHabits'], [
        {'key': 'cat:cat-misc@1', 'state': 'disabled'},
        {'key': _blackFriday, 'state': 'deleted'},
      ]);
    });

    test('a deleted habit stays deleted after export then restore on an '
        'empty database', () async {
      await deleteBlackFriday();
      final text = BackupCodec.encode(
        await exportBackup(newContainer().read(useCaseRefProvider)),
      );

      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final c = newContainer(empty);
      await restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(text));

      expect(await c.read(annualHabitRepositoryProvider).deleted(), {
        _blackFriday,
      });
      expect(await c.read(annualHabitRepositoryProvider).disabled(), isEmpty);
    });

    test('an old backup with a boolean enabled still restores', () async {
      final old = editedBackupJson((j) {
        j['annualHabits'] = [
          {'key': _blackFriday, 'enabled': false},
          {'key': 'cat:cat-misc@1', 'enabled': true},
        ];
      });
      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final c = newContainer(empty);

      await restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(old));

      final repo = c.read(annualHabitRepositoryProvider);
      expect(await repo.disabled(), {_blackFriday});
      expect(await repo.deleted(), isEmpty);
    });
  });
}
