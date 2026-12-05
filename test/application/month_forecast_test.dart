import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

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

  // The only history before November is Salle de sport on 31 Oct (29,90 €):
  // a daily average of 0,33 €.
  test(
    'current account: November spending plus the 30th insurance bill',
    () async {
      final f = await container.read(
        monthForecastProvider(
          const AccountFilter.account(DemoData.currentAccountId),
        ).future,
      );
      // Expenses of tx-02..tx-10: 89000+28480+14860+18430+9600+5897+4200+2340+420.
      expect(f.spent, const Money(173227));
      expect(f.variableDailyAverage, const Money(33));
      expect(f.remainingDays, 3);
      expect(f.remainingScheduled, const Money(5420));
      expect(f.total, const Money(178745));
    },
  );

  test('joint account: no scheduled payment falls in November', () async {
    final f = await container.read(
      monthForecastProvider(
        const AccountFilter.account(DemoData.jointAccountId),
      ).future,
    );
    expect(f.spent, const Money(31030));
    expect(f.remainingScheduled, const Money(0));
    expect(f.total, const Money(31030));
  });

  test('all accounts add up', () async {
    final f = await container.read(
      monthForecastProvider(const AccountFilter.all()).future,
    );
    expect(f.total, const Money(209775));
  });
}
