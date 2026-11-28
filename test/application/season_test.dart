import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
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

  Future<Season> season() =>
      container.read(seasonProvider(const AccountFilter.all()).future);

  test('12 coefficients computed from the demo history', () async {
    final s = await season();
    expect(s.coefficients, hasLength(12));
    // Coefficients of the VARIABLE spending only (the ten dated habit
    // operations of 2024 and 2025 and the scheduled Loyer of 3 November 2026
    // are left out), the current month included, independent computation:
    // per year, month total / mean of that year's months, averaged over the
    // years where the month exists. Variable monthly totals, in EUR:
    //   2024: Jan 950, Feb 550, Mar 950, Apr 970, May 980, Jun 1 020,
    //         Jul 1 220, Aug 1 280, Sep 1 080, Oct 960, Nov 945, Dec 882
    //   2025: Jan 930, Feb 510, Nov 935, Dec 838, the other months as 2024
    //   2026: Jan-Oct 1 000 x (1.12 1.18 0.95 0.97 0.98 1.02 1.22 1.28 1.08
    //         0.96), November 1 152,57 (2 042,57 of operations minus the
    //         890,00 Loyer, which is a scheduled occurrence).
    // February drops to 0.7246 (the 650 EUR winter holiday is no longer in
    // it) and December to 0.8797 (Christmas gifts and birthday are out).
    const expected = [
      0.9858,
      0.7246,
      0.9403,
      0.9601,
      0.9700,
      1.0096,
      1.2076,
      1.2670,
      1.0690,
      0.9502,
      0.9958,
      0.8797,
    ];
    for (var m = 0; m < 12; m++) {
      expect(s.coefficients[m], closeTo(expected[m], 0.0001), reason: '$m');
    }
  });

  test('the current month (November) and the next (December) are '
      'highlighted', () async {
    final s = await season();
    expect(s.currentMonth, 11);
    expect(s.nextMonth, 12);
  });

  test('the five habits come with estimate, window, account and history '
      'by year', () async {
    final s = await season();
    final byLabel = {for (final h in s.habits) h.habit.label: h};
    expect(byLabel.keys.toSet(), {
      'Black Friday',
      'Anniversaire',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Vacances d\'hiver',
    });
    final bf = byLabel['Black Friday']!;
    expect(bf.enabled, isTrue);
    expect(bf.habit.estimate.cents, 12000);
    expect(bf.habit.window.month, 11);
    expect(bf.habit.window.startDay, 28);
    expect(bf.habit.window.endDay, 29);
    expect(bf.habit.accountId, DemoData.currentAccountId);
    expect(
      {for (final e in bf.habit.occurrences.entries) e.key: e.value.cents},
      {2024: 11500, 2025: 12500},
    );
    final winter = byLabel['Vacances d\'hiver']!;
    expect(winter.habit.estimate.cents, 65000);
    expect(winter.habit.accountId, DemoData.jointAccountId);
  });

  test('disabling Black Friday removes its 120 EUR but its two past '
      'operations fall back into the November coefficient', () async {
    final before = await season();
    // 204 257 spent + 10 411 variable (3 608,70 cents a day x 3 days x 0,9616, the
    // November coefficient of the variable spending before November) + 5 420
    // insurance bill + 12 000 Black Friday.
    expect(before.forecast.cents, 232088);
    final bf = before.habits.firstWhere((h) => h.habit.label == 'Black Friday');

    await container
        .read(annualHabitRepositoryProvider)
        .setEnabled(bf.habit.key, enabled: false);
    final after = await container.refresh(
      seasonProvider(const AccountFilter.all()).future,
    );

    // Habits part 0; the 115 EUR and 125 EUR operations of November 2024 and
    // 2025 are variable again: the November coefficient becomes 1,0734 and
    // the variable part 3 608,70 x 3 x 1,0734 = 11 621: 204 257 + 11 621 +
    // 5 420.
    expect(after.forecast.cents, 221298);
    expect(
      after.habits.firstWhere((h) => h.habit.label == 'Black Friday').enabled,
      isFalse,
    );
  });
}
