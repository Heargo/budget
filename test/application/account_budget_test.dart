import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/category.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/budget_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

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

  setUp(() async {
    db = await demoDatabase();
    container = containerOn(db);
  });

  tearDown(() => db.close());

  Future<int> homeBudget(AccountFilter f) async {
    container.listen(monthSummaryProvider(f), (_, _) {});
    return (await container.read(monthSummaryProvider(f).future)).budget.cents;
  }

  Future<int> evolutionBudget(AccountFilter f) async {
    container.listen(evolutionProvider(f), (_, _) {});
    return (await container.read(evolutionProvider(f).future)).budget.cents;
  }

  Future<int> trendBudget(AccountFilter f) async {
    container.listen(trendProvider(f), (_, _) {});
    return (await container.read(trendProvider(f).future)).budget.cents;
  }

  test('without any account budget the shown budget is the categories 2 450 '
      'EUR everywhere', () async {
    for (final f in [
      const AccountFilter.all(),
      const AccountFilter.account('acc-current'),
    ]) {
      expect(await homeBudget(f), 245000);
      expect(await evolutionBudget(f), 245000);
      expect(await trendBudget(f), 245000);
    }
  });

  test('a Courant budget of 2 000 EUR is shown for Courant and, as the only '
      'account budget, for all accounts', () async {
    await setAccountBudget(db, 'acc-current', 200000);

    const courant = AccountFilter.account('acc-current');
    expect(await homeBudget(courant), 200000);
    expect(await evolutionBudget(courant), 200000);
    expect(await trendBudget(courant), 200000);
    expect(await homeBudget(const AccountFilter.all()), 200000);
    expect(await evolutionBudget(const AccountFilter.all()), 200000);
    expect(await trendBudget(const AccountFilter.all()), 200000);
    // Joint has no budget of its own: the categories.
    expect(await homeBudget(const AccountFilter.account('acc-joint')), 245000);
  });

  test('all accounts shows the sum of the account budgets 2 500 EUR', () async {
    await setAccountBudget(db, 'acc-current', 200000);
    await setAccountBudget(db, 'acc-joint', 50000);

    expect(await homeBudget(const AccountFilter.all()), 250000);
    expect(await evolutionBudget(const AccountFilter.all()), 250000);
    expect(await trendBudget(const AccountFilter.all()), 250000);
  });

  test('the fallback ignores an archived category (Divers 100 EUR)', () async {
    final categories = DriftCategoryRepository(db);
    final misc = (await categories.getById('cat-misc'))!;
    await categories.upsert(
      Category(
        id: misc.id,
        type: misc.type,
        name: misc.name,
        iconId: misc.iconId,
        colorRef: misc.colorRef,
        monthlyBudget: misc.monthlyBudget,
        archived: true,
      ),
    );

    expect(await homeBudget(const AccountFilter.all()), 235000);
    expect(await trendBudget(const AccountFilter.all()), 235000);
  });

  test('a budget of 2 000 EUR survives export then restore; the others stay '
      'without budget', () async {
    await setAccountBudget(db, 'acc-current', 200000);

    final json = BackupCodec.encode(
      await exportBackup(container.read(useCaseRefProvider)),
    );
    expect(json, contains('"monthlyBudgetCents": 200000'));

    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    await restoreBackup(
      containerOn(empty).read(useCaseRefProvider),
      BackupCodec.decode(json),
    );

    final rows = await empty
        .customSelect('SELECT id, monthly_budget FROM accounts')
        .get();
    expect(
      {
        for (final r in rows)
          r.read<String>('id'): r.read<int?>('monthly_budget'),
      },
      {'acc-current': 200000, 'acc-joint': null, 'acc-savings': null},
    );
  });

  test('a backup without monthlyBudgetCents on its accounts restores them '
      'without budget', () async {
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);

    await restoreBackup(
      containerOn(empty).read(useCaseRefProvider),
      BackupCodec.decode(backupV1Json()),
    );

    final rows = await empty
        .customSelect('SELECT monthly_budget FROM accounts')
        .get();
    expect(rows, hasLength(3));
    expect(rows.every((r) => r.read<int?>('monthly_budget') == null), isTrue);
  });
}
