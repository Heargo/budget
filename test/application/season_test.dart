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
    // Computed from seedDemoWithHistory (not the mockup's values).
    const expected = [
      1.0016,
      1.0553,
      0.8496,
      0.8675,
      0.8764,
      0.9122,
      1.0911,
      1.1447,
      0.9658,
      0.8585,
      1.2294,
      1.2219,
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

  test('the November forecast drops by 120 EUR when Black Friday is '
      'disabled', () async {
    final before = await season();
    expect(before.forecast.cents, 232141);
    final bf = before.habits.firstWhere((h) => h.habit.label == 'Black Friday');

    await container
        .read(annualHabitRepositoryProvider)
        .setEnabled(bf.habit.key, enabled: false);
    final after = await container.refresh(
      seasonProvider(const AccountFilter.all()).future,
    );

    expect(after.forecast.cents, 220141);
    expect(
      after.habits.firstWhere((h) => h.habit.label == 'Black Friday').enabled,
      isFalse,
    );
  });
}
