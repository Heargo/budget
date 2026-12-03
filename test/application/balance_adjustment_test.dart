import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/gap_review.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_fixtures.dart';
import '../helpers/gap_review_setup.dart';
import '../helpers/pump_app.dart';

Transaction _adjustment(
  String id,
  DateTime date,
  int cents, {
  String categoryId = 'cat-misc',
  String accountId = DemoData.currentAccountId,
}) => Transaction(
  id: id,
  accountId: accountId,
  date: date,
  amount: Money(cents),
  categoryId: categoryId,
  label: 'Ajustement de solde',
  source: TransactionSource.adjustment,
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('synchronisation', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = await demoDatabase();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          bankSourceProvider.overrideWithValue(
            FakeBankSource(transactions: loadBankFixture('five_cases')),
          ),
        ],
      );
      final repo = container.read(transactionRepositoryProvider);
      await repo.add(_adjustment('adj-old', DateTime(2026, 11, 10), -3217));
      await repo.add(
        Transaction(
          id: 'man-old',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 10),
          amount: const Money(-3218),
          categoryId: 'cat-misc',
          label: 'Saisie ancienne',
          source: TransactionSource.manual,
        ),
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('an adjustment older than 7 days is never a missing entry', () async {
      await container.read(runSyncProvider)();

      final sub = container.listen(openItemsProvider, (_, _) {});
      addTearDown(sub.close);
      final items = await container.read(openItemsProvider.future);
      final missing = items.whereType<MissingEntryItem>().map(
        (i) => i.manual.id,
      );
      expect(missing, contains('man-old'));
      expect(missing, isNot(contains('adj-old')));
    });
  });

  group('review of the gap', () {
    test('an adjustment dated today is not pending and cancels the part '
        'before the period', () async {
      final h = await gapHarness(
        extraEntries: [_adjustment('adj', DateTime(2026, 11, 27), -4500)],
      );
      h.container.listen(gapReviewProvider(gapAccount), (_, _) {});
      final state = await h.container.read(
        gapReviewProvider(gapAccount).future,
      );

      expect(state.appBalance, const Money(210362));
      expect(state.breakdown.gap, const Money(3960));
      expect(state.breakdown.pending, const Money(-3930));
      expect(state.breakdown.absent, const Money(-950));
      expect(state.breakdown.beforePeriod, const Money(0));
      expect(
        state.review.pendingAtBank.map((e) => e.id),
        isNot(contains('adj')),
      );
    });
  });

  group('backup', () {
    test('the adjustment comes back with its source after export then '
        'restore', () async {
      final db = await demoDatabase();
      addTearDown(db.close);
      final source = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
        ],
      );
      addTearDown(source.dispose);
      await source
          .read(transactionRepositoryProvider)
          .add(_adjustment('adj', DateTime(2026, 11, 27), -4500));
      final json = BackupCodec.encode(
        await exportBackup(source.read(useCaseRefProvider)),
      );

      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final target = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(empty),
          clockProvider.overrideWithValue(FixedClock(testNow)),
        ],
      );
      addTearDown(target.dispose);
      await restoreBackup(
        target.read(useCaseRefProvider),
        BackupCodec.decode(json),
      );

      final restored = await target
          .read(transactionRepositoryProvider)
          .getById('adj');
      expect(restored?.source, TransactionSource.adjustment);
      expect(restored?.amount, const Money(-4500));
      expect(restored?.categoryId, 'cat-misc');
    });
  });

  group('counts like an ordinary expense', () {
    late AppDatabase db;
    late ProviderContainer container;

    setUp(() async {
      db = await demoDatabase();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('balance, month spending and category spending', () async {
      final repo = container.read(transactionRepositoryProvider);
      final before = await container
          .read(accountRepositoryProvider)
          .watchBalance(DemoData.currentAccountId)
          .first;

      await repo.add(_adjustment('adj', DateTime(2026, 11, 27), -4500));

      final after = await container
          .read(accountRepositoryProvider)
          .watchBalance(DemoData.currentAccountId)
          .first;
      expect(after - before, const Money(-4500));
      final summary = await container.read(
        monthSummaryProvider(const AccountFilter.all()).future,
      );
      expect(summary.spent, const Money(208757));
      final rows = await container.read(
        categoryBreakdownProvider(const AccountFilter.all()).future,
      );
      final misc = rows.singleWhere((r) => r.category.id == 'cat-misc');
      expect(misc.spent, const Money(4500));
    });
  });
}
