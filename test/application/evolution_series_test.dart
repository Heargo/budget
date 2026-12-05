import 'package:budget/application/providers.dart';
import 'package:budget/application/stats.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

// Clock on 2026-11-27. With history: Aug, Sep and Oct 2026 spend 1 280 €,
// 1 080 € and 960 € in four equal parts on days 4, 11, 18 and 25 (average
// 110 666,67 € cents-rounded to 110 667 at the end of the month); Nov 2025
// spends 935 € in four parts of 233,75 € on days 4, 11, 18 and 25, then
// 125 € on the 28th (1 060 € for the month).

void main() {
  Future<Evolution> load(AppDatabase db) async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
    addTearDown(container.dispose);
    const filter = AccountFilter.all();
    container.listen(evolutionProvider(filter), (_, _) {});
    return container.read(evolutionProvider(filter).future);
  }

  group('with two years of history', () {
    late AppDatabase db;
    late Evolution data;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      data = await load(db);
    });

    tearDown(() => db.close());

    test('the 3-month average has one cumulative point per day of the '
        'month', () {
      final avg = data.series.average!;
      expect(avg.length, 30);
      expect(avg.first.day, 1);
      expect(avg.last.day, 30);
      expect(avg[0].amount.cents, 0);
      expect(avg[3].amount.cents, 26670); // day 4
      expect(avg[10].amount.cents, 54337); // day 11
      expect(avg[29].amount.cents, 109670); // day 30
    });

    test('the same month last year has one cumulative point per day', () {
      final ly = data.series.lastYear!;
      expect(ly.length, 30);
      expect(ly.first.day, 1);
      expect(ly.last.day, 30);
      expect(ly[2].amount.cents, 0); // day 3
      expect(ly[3].amount.cents, 23375); // day 4
      expect(ly[26].amount.cents, 93500); // day 27
      expect(ly[27].amount.cents, 106000); // day 28, Black Friday
      expect(ly[29].amount.cents, 106000); // day 30
    });

    test('the current month series are unchanged', () {
      expect(data.series.actual.last.day, 27);
      expect(data.series.actual.last.amount.cents, 204257);
    });
  });

  test('without history the average and last year series are absent', () async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Salle de sport on 31 Oct is the demo's only operation before November.
    await DriftTransactionRepository(db).delete('tx-19');
    final data = await load(db);

    expect(data.series.average, isNull);
    expect(data.series.lastYear, isNull);
    expect(data.series.actual.last.amount.cents, 204257);
  });
}
