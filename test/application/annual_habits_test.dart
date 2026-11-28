import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  final containers = <ProviderContainer>[];

  /// A fresh container on the same database (settings are re-read).
  ProviderContainer newContainer() {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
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

  test('the five habits of the spec are detected on the demo', () async {
    final habits = await newContainer().read(annualHabitsProvider.future);
    expect(habits.map((h) => h.habit.label).toSet(), {
      'Black Friday',
      'Anniversaire',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Vacances d\'hiver',
    });
    expect(habits.every((h) => h.enabled), isTrue);
  });

  test('November forecast (all) includes Black Friday, ~120 EUR', () async {
    final f = await newContainer().read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(f.habitsPart.cents, 12000);
  });

  test('disabling Black Friday removes its 120 EUR habit and turns it back into variable spending', () async {
    final before = await newContainer().read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    final habits = await newContainer().read(annualHabitsProvider.future);
    final blackFriday = habits.firstWhere(
      (h) => h.habit.label == 'Black Friday',
    );
    await newContainer()
        .read(annualHabitRepositoryProvider)
        .setEnabled(blackFriday.habit.key, enabled: false);

    final c = newContainer();
    final after = await c.read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(after.habitsPart.cents, 0);
    // Not 12 000 any more: the two past Black Friday operations become
    // variable again and raise the November coefficient (0,9616 to 1,0734):
    // 232 088 (before) - 12 000 (habit) + (11 621 - 10 411) (variable part).
    expect(before.total.cents, 232088);
    expect(after.total.cents, 221298);
    final again = await c.read(annualHabitsProvider.future);
    expect(
      again.firstWhere((h) => h.habit.label == 'Black Friday').enabled,
      isFalse,
    );
  });

  test('the forecast applies the seasonal coefficient of the month', () async {
    final synthetic = AppDatabase(NativeDatabase.memory());
    addTearDown(synthetic.close);
    await DriftAccountRepository(synthetic).add(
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
    final repo = DriftTransactionRepository(synthetic);
    var n = 0;
    Future<void> spend(DateTime d, int cents) => repo.add(
      Transaction(
        id: 't${n++}',
        accountId: 'a',
        date: d,
        amount: Money(-cents),
        // Unique labels: no yearly habit may be detected here.
        label: 'unique-${String.fromCharCodes([97 + n ~/ 26, 97 + n % 26])}',
        source: TransactionSource.manual,
      ),
    );
    // 2024 and 2025: 1 000 EUR a month, November 1 060, December 940:
    // the yearly mean is 1 000 so November's coefficient is 1.06.
    for (final year in [2024, 2025]) {
      for (var m = 1; m <= 12; m++) {
        await spend(
          DateTime(year, m, 1 + m),
          m == 11
              ? 106000
              : m == 12
              ? 94000
              : 100000,
        );
      }
    }
    // Aug+Sep+Oct 2026 (92 days): 3 680 EUR, i.e. 40 EUR a day.
    await spend(DateTime(2026, 8, 10), 100000);
    await spend(DateTime(2026, 9, 10), 120000);
    await spend(DateTime(2026, 10, 10), 148000);

    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(synthetic),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    addTearDown(c.dispose);
    final f = await c.read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(f.variableDailyAverage, const Money(4000));
    expect(f.remainingDays, 3);
    expect(f.habitsPart, const Money(0));
    // 4 000 cents x 3 days x 1.06 (not 12 000 without the coefficient).
    expect(f.total, const Money(12720));
  });
}
