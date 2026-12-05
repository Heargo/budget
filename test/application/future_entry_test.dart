import 'package:budget/application/entry.dart';
import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

/// Gives the test a `Ref`, which the use cases take like the screens'.
final _refProvider = Provider<Ref>((ref) => ref);

void main() {
  late AppDatabase db;
  final containers = <ProviderContainer>[];

  ProviderContainer containerAt(DateTime now) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(now)),
      ],
    );
    containers.add(c);
    return c;
  }

  setUp(() async {
    db = await demoDatabase();
  });

  tearDown(() async {
    for (final c in containers) {
      c.dispose();
    }
    containers.clear();
    await db.close();
  });

  Future<ScheduledPayment> schedule(
    ProviderContainer c, {
    required DateTime date,
    required Money amount,
    String label = 'Cadeau',
    String? categoryId,
    String? toAccountId,
    Recurrence? recurrence,
  }) async {
    final repository = c.read(scheduledPaymentRepositoryProvider);
    final before = (await repository.getAll()).map((p) => p.id).toSet();
    await scheduleEntry(
      repository: repository,
      date: date,
      recurrence: recurrence,
      accountId: DemoData.currentAccountId,
      amount: amount,
      label: label,
      categoryId: categoryId,
      toAccountId: toAccountId,
    );
    return (await repository.getAll()).singleWhere(
      (p) => !before.contains(p.id),
    );
  }

  Future<int> transactionCount() async =>
      (await db.select(db.transactions).get()).length;

  test('a one-off expense on 15 Dec is a bill with one occurrence on that '
      'day, and no transaction', () async {
    final c = containerAt(testNow);
    final before = await transactionCount();

    final p = await schedule(
      c,
      date: DateTime(2026, 12, 15),
      amount: const Money(-12000),
      categoryId: 'cat-groceries',
    );

    expect(p.kind, ScheduledPaymentKind.bill);
    expect(p.amount, const Money(-12000));
    expect(p.label, 'Cadeau');
    expect(p.accountId, DemoData.currentAccountId);
    expect(p.categoryId, 'cat-groceries');
    expect(p.recurrence.start, DateTime(2026, 12, 15));
    expect(p.recurrence.end, isA<CountEnd>().having((e) => e.n, 'n', 1));
    expect(p.recurrence.occurrence(0), DateTime(2026, 12, 15));
    expect(p.recurrence.occurrence(1), isNull);
    expect(p.nextDue, DateTime(2026, 12, 15));
    expect(await transactionCount(), before);
  });

  test('a future income is an income payment', () async {
    final p = await schedule(
      containerAt(testNow),
      date: DateTime(2026, 12, 20),
      amount: const Money(50000),
      label: 'Prime',
    );

    expect(p.kind, ScheduledPaymentKind.income);
    expect(p.amount, const Money(50000));
    expect(p.recurrence.occurrence(0), DateTime(2026, 12, 20));
    expect(p.recurrence.occurrence(1), isNull);
  });

  test(
    'a future transfer is a transfer payment with its destination',
    () async {
      final p = await schedule(
        containerAt(testNow),
        date: DateTime(2026, 12, 20),
        amount: const Money(-30000),
        label: 'Virement',
        toAccountId: DemoData.savingsAccountId,
      );

      expect(p.kind, ScheduledPaymentKind.transfer);
      expect(p.toAccountId, DemoData.savingsAccountId);
      expect(p.accountId, DemoData.currentAccountId);
      expect(p.recurrence.occurrence(1), isNull);
    },
  );

  test('a monthly repetition from 5 Jan keeps the chosen recurrence: first '
      'due date 5 Jan', () async {
    final p = await schedule(
      containerAt(testNow),
      date: DateTime(2027, 1, 5),
      amount: const Money(-4500),
      recurrence: Recurrence(
        start: DateTime(2027, 1, 5),
        interval: const Interval(1, IntervalUnit.month),
        end: const RecurrenceEnd.never(),
      ),
    );

    expect(p.kind, ScheduledPaymentKind.bill);
    expect(p.recurrence.end, isA<NeverEnd>());
    expect(p.nextDue, DateTime(2027, 1, 5));
    expect(p.recurrence.occurrence(1), DateTime(2027, 2, 5));
  });

  test('on 27 Nov the 15 Dec expense is not in November: spent and '
      'remaining scheduled are unchanged', () async {
    final c = containerAt(testNow);
    await schedule(
      c,
      date: DateTime(2026, 12, 15),
      amount: const Money(-12000),
    );

    final f = await c.read(
      monthForecastProvider(
        const AccountFilter.account(DemoData.currentAccountId),
      ).future,
    );

    expect(f.spent, const Money(173227));
    expect(f.remainingScheduled, const Money(5420));
    expect(f.total, const Money(178745));
  });

  test('the December forecast counts the 15 Dec expense once', () async {
    final baseline = await containerAt(DateTime(2026, 12, 1)).read(
      monthForecastProvider(
        const AccountFilter.account(DemoData.currentAccountId),
      ).future,
    );
    await schedule(
      containerAt(testNow),
      date: DateTime(2026, 12, 15),
      amount: const Money(-12000),
    );

    final f = await containerAt(DateTime(2026, 12, 1)).read(
      monthForecastProvider(
        const AccountFilter.account(DemoData.currentAccountId),
      ).future,
    );

    expect(
      f.remainingScheduled.cents - baseline.remainingScheduled.cents,
      12000,
    );
    expect(f.total.cents - baseline.total.cents, 12000);
  });

  test('the balance forecast has one −120 € event on 15 Dec', () async {
    final c = containerAt(testNow);
    await schedule(
      c,
      date: DateTime(2026, 12, 15),
      amount: const Money(-12000),
    );
    c.listen(balanceForecastProvider(DemoData.currentAccountId), (_, _) {});

    final result = await c.read(
      balanceForecastProvider(DemoData.currentAccountId).future,
    );

    final on15 = result.forecast.events.where(
      (e) => e.date == DateTime(2026, 12, 15) && e.amount.cents == -12000,
    );
    expect(on15, hasLength(1));
  });

  test('on 15 Dec the Cadeau expense becomes one −120 € operation linked to '
      'its payment, then the payment is finished', () async {
    final launch = containerAt(testNow);
    final payment = await schedule(
      launch,
      date: DateTime(2026, 12, 15),
      amount: const Money(-12000),
    );
    await materializeDueOccurrences(
      launch.read(_refProvider),
      DateTime(2026, 11, 27),
    );
    expect(
      (await db.select(db.transactions).get()).where(
        (t) => t.label == 'Cadeau',
      ),
      isEmpty,
    );

    final day = containerAt(DateTime(2026, 12, 15, 9));
    await materializeDueOccurrences(
      day.read(_refProvider),
      DateTime(2026, 12, 15),
    );
    await materializeDueOccurrences(
      day.read(_refProvider),
      DateTime(2026, 12, 15),
    );

    final created = (await db.select(db.transactions).get())
        .where((t) => t.label == 'Cadeau')
        .toList();
    expect(created, hasLength(1));
    expect(created.single.amount, -12000);
    expect(created.single.date, DateTime(2026, 12, 15));
    expect(created.single.scheduledPaymentId, payment.id);
    expect(created.single.accountId, DemoData.currentAccountId);
    final stored = (await day.read(scheduledPaymentRepositoryProvider).getAll())
        .singleWhere((p) => p.id == payment.id);
    expect(stored.nextDue, isNull);
  });
}
