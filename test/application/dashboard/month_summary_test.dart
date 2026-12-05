import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

void main() {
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

  Future<MonthSummary> summary(AccountFilter filter) =>
      container.read(monthSummaryProvider(filter).future);

  test('the account filter starts on all accounts', () {
    expect(container.read(accountFilterProvider), const AccountFilter.all());
  });

  test('all accounts: spending, budget, share', () async {
    final s = await summary(const AccountFilter.all());
    expect(s.spent, const Money(204257));
    expect(s.budget, const Money(245000));
    expect(s.budgetPercent, 83);
    // Opening balances plus all movements, savings account included.
    expect(s.balance, const Money(1153272));
  });

  test(
    'all accounts: top 4 categories by spending, with budget share',
    () async {
      final s = await summary(const AccountFilter.all());
      expect(s.topCategories.map((c) => c.category.id), [
        'cat-housing',
        'cat-groceries',
        'cat-restaurants',
        'cat-transport',
      ]);
      expect(s.topCategories.map((c) => c.spent), const [
        Money(89000),
        Money(52690),
        Money(24630),
        Money(14860),
      ]);
      // Rounded to the nearest percent: 98.9, 81.1, 98.5, 74.3.
      expect(s.topCategories.map((c) => c.budgetPercent), [99, 81, 99, 74]);
    },
  );

  test(
    'all accounts: only the 30 Nov insurance bill is still to come',
    () async {
      final s = await summary(const AccountFilter.all());
      expect(s.upcoming, hasLength(1));
      expect(s.upcoming.single.label, 'Assurance auto');
      expect(s.upcoming.single.amount, const Money(-5420));
      expect(s.upcoming.single.date, DateTime(2026, 11, 30));
    },
  );

  test('all accounts: the 6 latest operations, newest first', () async {
    final s = await summary(const AccountFilter.all());
    expect(s.recent.map((t) => t.id), [
      'tx-10',
      'tx-15',
      'tx-09',
      'tx-14',
      'tx-17',
      'tx-16',
    ]);
  });

  test('Compte courant: its own spending and operations', () async {
    final s = await summary(
      const AccountFilter.account(DemoData.currentAccountId),
    );
    expect(s.spent, const Money(173227));
    // No budget per account in the demo: the sum of category budgets again.
    expect(s.budget, const Money(245000));
    expect(s.budgetPercent, 71);
    expect(s.balance, const Money(214862));
    expect(s.topCategories.map((c) => c.category.id), [
      'cat-housing',
      'cat-groceries',
      'cat-restaurants',
      'cat-transport',
    ]);
    expect(s.upcoming.map((u) => u.label), ['Assurance auto']);
    expect(s.recent.map((t) => t.id), [
      'tx-10',
      'tx-15',
      'tx-09',
      'tx-17',
      'tx-16',
      'tx-21',
    ]);
  });

  test('Compte joint: nothing to come, only its five operations', () async {
    final s = await summary(
      const AccountFilter.account(DemoData.jointAccountId),
    );
    expect(s.spent, const Money(31030));
    expect(s.budget, const Money(245000));
    expect(s.budgetPercent, 13);
    expect(s.balance, const Money(96410));
    expect(s.upcoming, isEmpty);
    expect(s.recent.map((t) => t.id), [
      'tx-14',
      'tx-13',
      'tx-20',
      'tx-12',
      'tx-11',
    ]);
  });
}
