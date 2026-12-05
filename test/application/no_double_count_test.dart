import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/forecast/spending_classification.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/habit_fixtures.dart';
import '../helpers/pump_app.dart';

// Expected public API (lib/application/forecast.dart):
//   final spendingClassesProvider =
//       FutureProvider<Map<String, SpendingClass>>(...)
//   classification (domain `classifySpending`) of every past expense of the
//   history, keyed by transaction id, with the habits the user switched off
//   passed as disabled. Forecast, daily average and coefficients read it.

void main() {
  final containers = <ProviderContainer>[];
  final databases = <AppDatabase>[];

  ProviderContainer containerOn(AppDatabase db) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    containers.add(c);
    return c;
  }

  Future<AppDatabase> demoWithHistory() async {
    final db = AppDatabase(NativeDatabase.memory());
    databases.add(db);
    await seedDemoWithHistory(db);
    return db;
  }

  tearDown(() async {
    for (final c in containers) {
      c.dispose();
    }
    containers.clear();
    for (final db in databases) {
      await db.close();
    }
    databases.clear();
  });

  group('demo with history', () {
    test('the month forecast is spent + variable + scheduled + habits, with '
        'no operation counted twice', () async {
      final f = await containerOn(await demoWithHistory())
          .read(monthForecastProvider(const AccountFilter.all()).future);
      // Spent so far: all the November operations (2 042,57 EUR).
      expect(f.spent, const Money(204257));
      // Aug-Oct 2026 variable spending: 1 280 + 1 080 + 960 EUR = 3 320 EUR
      // over 92 days = 36,087 EUR a day, i.e. 3 609 cents.
      expect(f.variableDailyAverage, const Money(3609));
      expect(f.remainingDays, 3);
      // Variable part: 36,0870 (unrounded) x 3 days x 0,9616 (November
      // coefficient of the variable spending) = 104,11 EUR. Then the
      // insurance bill of the 30th and Black Friday on the 28th.
      expect(f.remainingScheduled, const Money(5420));
      expect(f.habitsPart, const Money(12000));
      expect(f.total, const Money(204257 + 10411 + 5420 + 12000));
    });

    test('every past expense is in exactly one class', () async {
      final c = containerOn(await demoWithHistory());
      final classes = await c.read(spendingClassesProvider.future);
      int count(SpendingClass k) => classes.values.where((v) => v == k).length;

      // 10 habit operations (5 habits x 2 years), the November Loyer
      // (a scheduled occurrence), 136 uncategorized "Dépenses ..." of the 34
      // months of history, the 17 other November expenses and Salle de sport
      // of 31 October: 165 in all.
      expect(classes, hasLength(165));
      expect(count(SpendingClass.habit), 10);
      expect(count(SpendingClass.scheduled), 1);
      expect(count(SpendingClass.variable), 154);
      expect(classes['tx-02'], SpendingClass.scheduled);
      expect(classes['hist-2024-12-v0'], SpendingClass.variable);
      // Income is not classified.
      expect(classes.containsKey('tx-01'), isFalse);
      // Cadeaux de Noël 2025 (20 December) is a habit operation.
      final gifts = classes.entries.where(
        (e) => e.key.startsWith('hist-2025-12-') && !e.key.contains('-v'),
      );
      expect(gifts.map((e) => e.value), everyElement(SpendingClass.habit));
      expect(gifts, hasLength(2));
    });

    test('imported operations at the amount of a scheduled payment do not '
        'enter the daily average', () async {
      final db = await demoWithHistory();
      // The demo's monthly Loyer (sp-04, 890,00 EUR on the 2nd, current
      // account) imported by the bank on 3 August, 3 September, 3 October,
      // without any scheduledPaymentId.
      final repo = DriftTransactionRepository(db);
      for (final month in [8, 9, 10]) {
        await repo.add(
          Transaction(
            id: 'import-loyer-$month',
            accountId: 'acc-current',
            date: DateTime(2026, month, 3),
            amount: const Money(-89000),
            categoryId: 'cat-housing',
            label: 'Loyer',
            source: TransactionSource.bank,
          ),
        );
      }
      final c = containerOn(db);
      final f = await c.read(
        monthForecastProvider(const AccountFilter.all()).future,
      );
      expect(f.variableDailyAverage, const Money(3609));
      expect(f.total, const Money(232088));
      final classes = await c.read(spendingClassesProvider.future);
      expect(classes['import-loyer-9'], SpendingClass.scheduled);
    });

    test('a small habit still ahead this month counts in the forecast '
        'whether it is shown or folded', () async {
      final db = await demoWithHistory();
      await addSmallHabits(db, november: true);
      final f = await containerOn(db)
          .read(monthForecastProvider(const AccountFilter.all()).future);
      // Chocolats: 35 EUR in 2024, 45 EUR in 2025, estimate 40 EUR.
      expect(f.habitsPart, const Money(12000 + 4000));
      // The coefficients are those of the variable spending: unchanged.
      expect(f.total, const Money(232088 + 4000));
    });
  });

  group('synthetic history', () {
    Future<AppDatabase> synthetic() async {
      final db = AppDatabase(NativeDatabase.memory());
      databases.add(db);
      await DriftAccountRepository(db).add(
        const Account(
          id: 'a',
          name: 'A',
          shortName: 'A',
          number: '0001',
          kind: AccountKind.current,
          colorRef: ColorRef.palette(0),
          openingBalance: Money(0),
        ),
      );
      return db;
    }

    Future<void> spend(
      AppDatabase db,
      String id,
      DateTime date,
      int cents, {
      String label = '',
    }) => DriftTransactionRepository(db).add(
      Transaction(
        id: id,
        accountId: 'a',
        date: date,
        amount: Money(-cents),
        label: label.isEmpty ? 'unique-$id' : label,
        source: TransactionSource.manual,
      ),
    );

    /// Aug, Sep, Oct 2026: 3 680 EUR of variable spending (40 EUR a day over
    /// 92 days) plus a 500 EUR habit on 12 Oct 2025 and 14 Oct 2026.
    Future<AppDatabase> withOctoberHabit() async {
      final db = await synthetic();
      await spend(db, 'aug', DateTime(2026, 8, 10), 100000);
      await spend(db, 'sep', DateTime(2026, 9, 10), 120000);
      await spend(db, 'oct', DateTime(2026, 10, 10), 148000);
      await spend(
        db,
        'h25',
        DateTime(2025, 10, 12),
        50000,
        label: 'Anniversaire',
      );
      await spend(
        db,
        'h26',
        DateTime(2026, 10, 14),
        50000,
        label: 'Anniversaire',
      );
      return db;
    }

    test('a habit operation of the last 3 months stays out of the daily '
        'average', () async {
      final f = await containerOn(await withOctoberHabit())
          .read(monthForecastProvider(const AccountFilter.all()).future);
      // 368 000 / 92 = 4 000 a day, not (368 000 + 50 000) / 92 = 4 543.
      expect(f.variableDailyAverage, const Money(4000));
      // No November in the variable history: coefficient 1.
      expect(f.total, const Money(12000));
    });

    test('a disabled habit enters the daily average', () async {
      final db = await withOctoberHabit();
      await containerOn(db)
          .read(annualHabitRepositoryProvider)
          .setEnabled('label:anniversaire@10', enabled: false);
      final f = await containerOn(db)
          .read(monthForecastProvider(const AccountFilter.all()).future);
      // (368 000 + 50 000) / 92 = 4 543,48 a day; x 3 days = 13 630.
      expect(f.variableDailyAverage, const Money(4543));
      expect(f.total, const Money(13630));
    });

    test('December coefficient no longer includes the Christmas gifts '
        'detected as a habit', () async {
      final db = await synthetic();
      for (final year in [2024, 2025]) {
        for (var m = 1; m <= 12; m++) {
          await spend(db, 'v$year-$m', DateTime(year, m, 5), 100000);
        }
        await spend(
          db,
          'gift$year',
          DateTime(year, 12, 28),
          42000,
          label: 'Cadeaux de Noël',
        );
      }
      final s = await containerOn(db)
          .read(seasonProvider(const AccountFilter.all()).future);
      // Variable spending is 1 000 EUR every month: every coefficient is 1.
      // (With the gifts it would be 1 420 / 1 035 = 1,37 for December.)
      expect(s.coefficients[11], closeTo(1.0, 1e-9));
      expect(s.coefficients[10], closeTo(1.0, 1e-9));
      expect(s.habits.map((h) => h.habit.label), contains('Cadeaux de Noël'));
    });
  });
}
