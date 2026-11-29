import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/dashboard/month_summary.dart';
import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  ProviderContainer containerAt(DateTime now) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(now)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() async {
    db = await demoDatabase();
    container = containerAt(testNow);
  });

  tearDown(() => db.close());

  Ref ref(ProviderContainer c) => c.read(useCaseRefProvider);

  DriftScheduledPaymentRepository repo() => DriftScheduledPaymentRepository(db);

  Future<ScheduledPayment> payment(String id) async =>
      (await repo().getAll()).firstWhere((p) => p.id == id);

  Future<List<TransactionRow>> rowsOf(String id) async =>
      (await db.select(db.transactions).get())
          .where((t) => t.scheduledPaymentId == id)
          .toList();

  test('a payment paused in the database stays paused when read back, and '
      'the others stay active', () async {
    await repo().upsert((await payment('sp-01')).copyWith(active: false));

    expect((await payment('sp-01')).active, isFalse);
    expect((await payment('sp-02')).active, isTrue);
  });

  test('materializeDueOccurrences creates nothing for a paused payment: on '
      '1 Dec, Salaire paused gives only the transfer pair', () async {
    await repo().upsert((await payment('sp-02')).copyWith(active: false));

    await materializeDueOccurrences(ref(container), DateTime(2026, 11, 27));
    await materializeDueOccurrences(ref(container), DateTime(2026, 12, 1));

    expect(await rowsOf('sp-02'), isEmpty);
    expect(await rowsOf('sp-03'), hasLength(2));
  });

  test('setScheduledPaymentActive(false) pauses the payment', () async {
    await setScheduledPaymentActive(ref(container), 'sp-01', false);

    expect((await payment('sp-01')).active, isFalse);
  });

  test('paused 27 Nov to 5 Dec, reactivating on 5 Dec sets materializedThrough '
      'to 4 Dec and the 30 Nov bill is not created', () async {
    await materializeDueOccurrences(ref(container), DateTime(2026, 11, 27));
    await setScheduledPaymentActive(ref(container), 'sp-01', false);
    final later = containerAt(DateTime(2026, 12, 5, 9));

    await setScheduledPaymentActive(ref(later), 'sp-01', true);

    final p = await payment('sp-01');
    expect(p.active, isTrue);
    expect(p.materializedThrough, DateTime(2026, 12, 4));
    await materializeDueOccurrences(ref(later), DateTime(2026, 12, 5));
    expect(await rowsOf('sp-01'), isEmpty);
    expect(p.nextDue!.isAfter(DateTime(2026, 12, 5)), isTrue);
  });

  test('after the reactivation the next quarterly bill is materialized '
      'normally', () async {
    await materializeDueOccurrences(ref(container), DateTime(2026, 11, 27));
    await setScheduledPaymentActive(ref(container), 'sp-01', false);
    final later = containerAt(DateTime(2026, 12, 5, 9));
    await setScheduledPaymentActive(ref(later), 'sp-01', true);
    await materializeDueOccurrences(ref(later), DateTime(2026, 12, 5));

    await materializeDueOccurrences(ref(later), DateTime(2027, 3, 31));

    final rows = await rowsOf('sp-01');
    expect(rows, hasLength(1));
    expect(rows.single.amount, -5420);
    expect(rows.single.date.isAfter(DateTime(2026, 12, 5)), isTrue);
    expect(rows.single.date.isBefore(DateTime(2027, 4)), isTrue);
  });

  test('updateScheduledPayment replaces Loyer 890 -> 910 EUR: the payment '
      'changes, the rent already recorded stays at 890 EUR', () async {
    await DriftTransactionRepository(db).add(
      Transaction(
        id: 'tx-rent-nov',
        accountId: DemoData.currentAccountId,
        date: DateTime(2026, 11, 2),
        amount: const Money(-89000),
        categoryId: 'cat-housing',
        label: 'Loyer',
        source: TransactionSource.manual,
        scheduledPaymentId: 'sp-04',
      ),
    );
    final old = await payment('sp-04');

    await updateScheduledPayment(
      ref(container),
      ScheduledPayment(
        id: old.id,
        accountId: old.accountId,
        amount: const Money(-91000),
        categoryId: old.categoryId,
        label: old.label,
        kind: old.kind,
        recurrence: old.recurrence,
        materializedThrough: old.materializedThrough,
      ),
    );

    final p = await payment('sp-04');
    expect(p.amount, const Money(-91000));
    expect(p.nextDue, DateTime(2026, 12, 2));
    expect((await repo().getAll()), hasLength(12));
    final past = (await rowsOf('sp-04')).single;
    expect(past.id, 'tx-rent-nov');
    expect(past.amount, -89000);
  });

  test('changing the repetition monthly -> quarterly moves the next dates: '
      'Loyer on 2 Dec then 2 Mar', () async {
    final old = await payment('sp-04');

    await updateScheduledPayment(
      ref(container),
      ScheduledPayment(
        id: old.id,
        accountId: old.accountId,
        amount: old.amount,
        categoryId: old.categoryId,
        label: old.label,
        kind: old.kind,
        recurrence: RecurrencePreset.quarterly.toRecurrence(
          start: DateTime(2026, 12, 2),
        ),
      ),
    );

    final p = await payment('sp-04');
    expect(p.recurrence.interval, const Interval(3, IntervalUnit.month));
    expect(p.recurrence.occurrence(0), DateTime(2026, 12, 2));
    expect(p.recurrence.occurrence(1), DateTime(2027, 3, 2));
  });

  test('a paused Assurance auto leaves "Prélèvements à venir" of the month '
      'summary', () async {
    final before = await container.read(
      monthSummaryProvider(const AccountFilter.all()).future,
    );
    expect(before.upcoming.map((u) => u.label), contains('Assurance auto'));
    await setScheduledPaymentActive(ref(container), 'sp-01', false);
    final fresh = containerAt(testNow);

    final after = await fresh.read(
      monthSummaryProvider(const AccountFilter.all()).future,
    );

    expect(
      after.upcoming.map((u) => u.label),
      isNot(contains('Assurance auto')),
    );
  });

  test('pausing Assurance auto raises the 30-day balance of the current '
      'account by 54,20 EUR', () async {
    Future<Money> in30(ProviderContainer c) async {
      final provider = balanceForecastProvider(DemoData.currentAccountId);
      c.listen(provider, (_, _) {});
      final f = await c.read(provider.future);
      return f.forecast.points.last.balance;
    }

    final before = await in30(container);
    await setScheduledPaymentActive(ref(container), 'sp-01', false);
    final after = await in30(containerAt(testNow));

    expect(after - before, const Money(5420));
  });
}
