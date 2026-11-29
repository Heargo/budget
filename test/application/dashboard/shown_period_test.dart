import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/dashboard/shown_period.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/dashboard/period.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/budget_fixtures.dart';
import '../../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    // The current account has a monthly budget of 9 300,00 EUR (31 000 cents
    // a day in November, 30 000 in December). October 2026 has four
    // uncategorized expenses of 240,00 EUR (days 4, 11, 18, 25).
    db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    await setAccountBudget(db, DemoData.currentAccountId, 930000);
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

  void select(PeriodUnit unit, DateTime date) => container
      .read(shownPeriodProvider.notifier)
      .select(Period.containing(unit, date));

  test('the shown period starts on the current month', () {
    expect(
      container.read(shownPeriodProvider),
      Period(PeriodUnit.month, DateTime(2026, 11)),
    );
  });

  test('by default: the current month, with its forecast', () async {
    final s = await summary();
    expect(s.spent, const Money(204257));
    expect(s.budget, const Money(930000));
    expect(s.hasForecast, isTrue);
    expect(s.monthlyAverage, isNull);
  });

  test('October: real total and operations, no forecast', () async {
    select(PeriodUnit.month, DateTime(2026, 10));
    final s = await summary();

    expect(s.spent, const Money(96000));
    expect(s.hasForecast, isFalse);
    expect(s.upcoming, isEmpty);
    expect(s.recent.map((t) => t.label), [
      'Dépenses 2026-10 #3',
      'Dépenses 2026-10 #2',
      'Dépenses 2026-10 #1',
      'Dépenses 2026-10 #0',
    ]);
  });

  test('the week of 23-29 November: spent 23 to 27, 7 x budget / 30', () async {
    select(PeriodUnit.week, DateTime(2026, 11, 25));
    final s = await summary();

    expect(container.read(shownPeriodProvider).start, DateTime(2026, 11, 23));
    expect(s.spent, const Money(2760));
    expect(s.budget, const Money(217000));
    expect(s.remaining, const Money(214240));
    expect(s.hasForecast, isFalse);
    expect(s.monthlyAverage, isNull);
    expect(s.recent.map((t) => t.label), ['Boulangerie', 'Carrefour City']);
  });

  test('a past week: its own operations and budget', () async {
    select(PeriodUnit.week, DateTime(2026, 10, 19));
    final s = await summary();

    expect(s.spent, const Money(24000));
    // 7 x 9 300,00 / 31.
    expect(s.budget, const Money(210000));
    expect(s.hasForecast, isFalse);
    expect(s.recent.map((t) => t.label), ['Dépenses 2026-10 #3']);
  });

  test('today: the day operations, budget / 30', () async {
    select(PeriodUnit.day, DateTime(2026, 11, 27));
    final s = await summary();

    expect(s.spent, const Money(420));
    expect(s.budget, const Money(31000));
    expect(s.remaining, const Money(30580));
    expect(s.hasForecast, isFalse);
    expect(s.recent.map((t) => t.label), ['Boulangerie']);
  });

  test('yesterday: only that day', () async {
    select(PeriodUnit.day, DateTime(2026, 11, 26));
    final s = await summary();

    expect(s.spent, const Money(2340));
    expect(s.recent.map((t) => t.label), ['Carrefour City']);
  });

  test(
    '2026: spent since January, budget x 12, average over 11 months',
    () async {
      select(PeriodUnit.year, DateTime(2026, 6, 15));
      final s = await summary();

      expect(s.spent, const Money(1280257));
      expect(s.budget, const Money(11160000));
      expect(s.remaining, const Money(9879743));
      expect(s.monthlyAverage, const Money(116387));
      expect(s.hasForecast, isFalse);
    },
  );

  test('the forecast is only for the current month', () async {
    for (final (unit, date) in [
      (PeriodUnit.day, DateTime(2026, 11, 27)),
      (PeriodUnit.week, DateTime(2026, 11, 27)),
      (PeriodUnit.year, DateTime(2026, 11, 27)),
      (PeriodUnit.month, DateTime(2026, 10)),
    ]) {
      select(unit, date);
      expect((await summary()).hasForecast, isFalse, reason: '$unit $date');
    }
    select(PeriodUnit.month, DateTime(2026, 11));
    expect((await summary()).hasForecast, isTrue);
  });

  test('the account filter applies to the chosen period', () async {
    select(PeriodUnit.week, DateTime(2026, 11, 23));

    final joint = await summary(
      const AccountFilter.account(DemoData.jointAccountId),
    );
    expect(joint.spent, const Money(0));
    expect(joint.recent, isEmpty);

    final current = await summary(
      const AccountFilter.account(DemoData.currentAccountId),
    );
    expect(current.spent, const Money(2760));
  });

  test('choosing the current month again brings the forecast back', () async {
    select(PeriodUnit.week, DateTime(2026, 11, 23));
    expect((await summary()).hasForecast, isFalse);

    select(PeriodUnit.month, DateTime(2026, 11));
    final s = await summary();
    expect(s.spent, const Money(204257));
    expect(s.hasForecast, isTrue);
  });
}
