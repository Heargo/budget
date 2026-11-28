import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/dashboard/shown_month.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    // October 2026 has four uncategorized current-account expenses of
    // 240,00 EUR (days 4, 11, 18, 25): 960,00 EUR in all.
    db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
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

  Future<MonthSummary> summary([
    AccountFilter filter = const AccountFilter.all(),
  ]) => container.read(monthSummaryProvider(filter).future);

  test('the shown month starts on the Clock month', () {
    expect(container.read(shownMonthProvider), DateTime(2026, 11));
  });

  test(
    'by default the summary is the current month, with its forecast',
    () async {
      final s = await summary();
      expect(s.spent, const Money(204257));
      expect(s.hasForecast, isTrue);
    },
  );

  test('October: real total and operations, no forecast', () async {
    container.read(shownMonthProvider.notifier).select(DateTime(2026, 10));
    final s = await summary();

    expect(container.read(shownMonthProvider), DateTime(2026, 10));
    expect(s.spent, const Money(96000));
    expect(s.hasForecast, isFalse);
    expect(s.upcoming, isEmpty);
    expect(s.recent.map((t) => t.label), [
      'Dépenses 2026-10 #3',
      'Dépenses 2026-10 #2',
      'Dépenses 2026-10 #1',
      'Dépenses 2026-10 #0',
    ]);
    expect(s.recent.map((t) => t.date), [
      DateTime(2026, 10, 25),
      DateTime(2026, 10, 18),
      DateTime(2026, 10, 11),
      DateTime(2026, 10, 4),
    ]);
  });

  test('selecting a day inside a month shows that whole month', () async {
    container.read(shownMonthProvider.notifier).select(DateTime(2026, 10, 17));
    expect(container.read(shownMonthProvider), DateTime(2026, 10));
    expect((await summary()).spent, const Money(96000));
  });

  test('the account filter applies to the chosen month', () async {
    container.read(shownMonthProvider.notifier).select(DateTime(2026, 10));

    final joint = await summary(
      const AccountFilter.account(DemoData.jointAccountId),
    );
    expect(joint.spent, const Money(0));
    expect(joint.recent, isEmpty);

    final current = await summary(
      const AccountFilter.account(DemoData.currentAccountId),
    );
    expect(current.spent, const Money(96000));
  });

  test('going back to the current month brings the forecast back', () async {
    final notifier = container.read(shownMonthProvider.notifier)
      ..select(DateTime(2026, 10));
    expect((await summary()).hasForecast, isFalse);

    notifier.select(DateTime(2026, 11));
    final s = await summary();
    expect(s.spent, const Money(204257));
    expect(s.hasForecast, isTrue);
  });

  test(
    'selectable months: with operations, newest first, none after today',
    () async {
      await DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-future',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 12, 3),
          amount: const Money(-1000),
          label: 'Futur',
          source: TransactionSource.manual,
        ),
      );

      final months = await container.read(selectableMonthsProvider.future);

      // January 2024 to November 2026: 35 months.
      expect(months, hasLength(35));
      expect(months.first, DateTime(2026, 11));
      expect(months[1], DateTime(2026, 10));
      expect(months.last, DateTime(2024, 1));
      expect(months, isNot(contains(DateTime(2026, 12))));
    },
  );
}
