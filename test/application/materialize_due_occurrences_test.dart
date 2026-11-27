import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Gives the test a `Ref`, which the use cases take like the screens'.
final _refProvider = Provider<Ref>((ref) => ref);

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  ProviderContainer containerAt(DateTime now) => ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(now)),
    ],
  );

  setUp(() async {
    db = await demoDatabase();
    container = containerAt(testNow);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> materialize(DateTime today) =>
      materializeDueOccurrences(container.read(_refProvider), today);

  Future<List<TransactionRow>> scheduledRows() async {
    final rows = await db.select(db.transactions).get();
    return rows.where((t) => t.scheduledPaymentId != null).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  Future<DateTime?> materializedThrough(String id) async {
    final all = await DriftScheduledPaymentRepository(db).watchAll().first;
    return all.firstWhere((p) => p.id == id).materializedThrough;
  }

  test('on 27 Nov nothing is created (no due date on that day) and every '
      'payment becomes materialized through 27 Nov', () async {
    final before = await db.select(db.transactions).get();

    await materialize(DateTime(2026, 11, 27));

    expect(await db.select(db.transactions).get(), hasLength(before.length));
    expect(await scheduledRows(), isEmpty);
    for (final id in ['sp-01', 'sp-02', 'sp-03', 'sp-12']) {
      expect(await materializedThrough(id), DateTime(2026, 11, 27));
    }
  });

  test(
    'a payment never materialized only counts from today: on 1 Dec, '
    'Salaire and Virement → Joint are created, not the 30 Nov bill',
    () async {
      await materialize(DateTime(2026, 12, 1));

      final rows = await scheduledRows();
      expect(
        rows.map((t) => t.scheduledPaymentId).toSet(),
        equals({'sp-02', 'sp-03'}),
      );
      expect(rows, hasLength(3));
    },
  );

  test('27 Nov then 1 Dec creates Salaire +2 650 € on the current account '
      'on 1 Dec 2026, manual, linked to sp-02', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 1));

    final salary = (await scheduledRows()).singleWhere(
      (t) => t.scheduledPaymentId == 'sp-02',
    );
    expect(salary.accountId, DemoData.currentAccountId);
    expect(salary.date, DateTime(2026, 12, 1));
    expect(salary.amount, 265000);
    expect(salary.categoryId, 'cat-salary');
    expect(salary.label, 'Salaire');
    expect(salary.source, 'manual');
    expect(salary.transferId, isNull);
  });

  test('27 Nov then 1 Dec creates Virement → Joint as a transfer pair: '
      '-400 € on the current account, +400 € on the joint one, same '
      'transferId', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 1));

    final pair = (await scheduledRows())
        .where((t) => t.scheduledPaymentId == 'sp-03')
        .toList();
    expect(pair, hasLength(2));
    final out = pair.singleWhere((t) => t.amount < 0);
    final into = pair.singleWhere((t) => t.amount > 0);
    expect(out.accountId, DemoData.currentAccountId);
    expect(out.amount, -40000);
    expect(into.accountId, DemoData.jointAccountId);
    expect(into.amount, 40000);
    expect(out.transferId, isNotNull);
    expect(into.transferId, out.transferId);
    expect(out.date, DateTime(2026, 12, 1));
    expect(into.date, DateTime(2026, 12, 1));
    expect(out.source, 'manual');
    expect(into.source, 'manual');
  });

  test('27 Nov then 1 Dec also catches up the 30 Nov insurance bill '
      '-54,20 €', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 1));

    final bill = (await scheduledRows()).singleWhere(
      (t) => t.scheduledPaymentId == 'sp-01',
    );
    expect(bill.date, DateTime(2026, 11, 30));
    expect(bill.amount, -5420);
    expect(bill.categoryId, 'cat-transport');
    expect(bill.source, 'manual');
    expect(await scheduledRows(), hasLength(4));
  });

  test('materializedThrough moves to the day of the call, so nextDue of '
      'Salaire becomes 1 Jan 2027', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 1));

    expect(await materializedThrough('sp-02'), DateTime(2026, 12, 1));
    final all = await DriftScheduledPaymentRepository(db).watchAll().first;
    expect(
      all.firstWhere((p) => p.id == 'sp-02').nextDue,
      DateTime(2027, 1, 1),
    );
  });

  test('a second call on 1 Dec creates nothing and changes nothing', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 1));
    final first = await scheduledRows();

    await materialize(DateTime(2026, 12, 1));

    final second = await scheduledRows();
    expect(second, hasLength(4));
    expect(second.map((t) => t.id), first.map((t) => t.id));
  });

  test('after a gap, every missed occurrence is created: Panier bio on 3, '
      '10 and 17 Dec -32 € on the joint account', () async {
    await materialize(DateTime(2026, 11, 27));
    await materialize(DateTime(2026, 12, 20));

    final baskets = (await scheduledRows())
        .where((t) => t.scheduledPaymentId == 'sp-10')
        .toList();
    expect(baskets.map((t) => t.date).toList()..sort(), [
      DateTime(2026, 12, 3),
      DateTime(2026, 12, 10),
      DateTime(2026, 12, 17),
    ]);
    expect(baskets.every((t) => t.amount == -3200), isTrue);
    expect(
      baskets.every((t) => t.accountId == DemoData.jointAccountId),
      isTrue,
    );
  });

  test('a payment due today and not yet materialized is materialized, then '
      'counted once in the forecast: Panier bio on 3 Dec', () async {
    container.dispose();
    container = containerAt(DateTime(2026, 12, 3, 10));

    await materialize(DateTime(2026, 12, 3));
    await materialize(DateTime(2026, 12, 3));

    final f = await container.read(
      monthForecastProvider(
        const AccountFilter.account(DemoData.jointAccountId),
      ).future,
    );
    // Spent: the 3 Dec basket once. Remaining: baskets on 10, 17, 24, 31 Dec
    // (4 × 3 200) and Assurance habitation on 10 Dec (2 150).
    expect(f.spent, const Money(3200));
    expect(f.remainingScheduled, const Money(14950));
  });
}
