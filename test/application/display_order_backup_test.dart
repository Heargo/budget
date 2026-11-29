import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/category.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  ProviderContainer containerOn(AppDatabase database) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<List<String>> accountIds(AppDatabase db) async =>
      (await DriftAccountRepository(
        db,
      ).watchAll().first).map((a) => a.id).toList();

  Future<List<String>> categoryIds(AppDatabase db, CategoryType type) async =>
      (await DriftCategoryRepository(db).watchAll().first)
          .where((c) => c.type == type)
          .map((c) => c.id)
          .toList();

  const expenseOrder = [
    'cat-restaurants',
    'cat-groceries',
    'cat-housing',
    'cat-transport',
    'cat-leisure',
    'cat-subscriptions',
    'cat-health',
    'cat-misc',
  ];

  test('the order of accounts and categories survives export then restore '
      'on an empty database', () async {
    final source = await demoDatabase();
    addTearDown(source.close);
    await DriftAccountRepository(source)
        .reorder(['acc-savings', 'acc-current', 'acc-joint']);
    await DriftCategoryRepository(source).reorder(expenseOrder);
    final json = BackupCodec.encode(
      await exportBackup(containerOn(source).read(useCaseRefProvider)),
    );

    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);
    await restoreBackup(
      containerOn(target).read(useCaseRefProvider),
      BackupCodec.decode(json),
    );

    expect(await accountIds(target), [
      'acc-savings',
      'acc-current',
      'acc-joint',
    ]);
    expect(await categoryIds(target, CategoryType.expense), expenseOrder);
    expect(await categoryIds(target, CategoryType.income), [
      'cat-salary',
      'cat-refund',
      'cat-other-income',
    ]);
  });

  test('a restore replaces the order of a database already in another '
      'order', () async {
    final source = await demoDatabase();
    addTearDown(source.close);
    await DriftAccountRepository(source)
        .reorder(['acc-savings', 'acc-current', 'acc-joint']);
    final json = BackupCodec.encode(
      await exportBackup(containerOn(source).read(useCaseRefProvider)),
    );

    final target = await demoDatabase();
    addTearDown(target.close);
    await DriftAccountRepository(target)
        .reorder(['acc-joint', 'acc-savings', 'acc-current']);
    await restoreBackup(
      containerOn(target).read(useCaseRefProvider),
      BackupCodec.decode(json),
    );

    expect(await accountIds(target), [
      'acc-savings',
      'acc-current',
      'acc-joint',
    ]);
  });

  test('an old backup without order restores without error, in the order '
      'of the file', () async {
    final target = AppDatabase(NativeDatabase.memory());
    addTearDown(target.close);

    await restoreBackup(
      containerOn(target).read(useCaseRefProvider),
      BackupCodec.decode(backupV1Json()),
    );

    expect(await accountIds(target), [
      'acc-current',
      'acc-joint',
      'acc-savings',
    ]);
    expect(await categoryIds(target, CategoryType.expense), hasLength(8));
    expect(await categoryIds(target, CategoryType.income), hasLength(3));
  });
}
