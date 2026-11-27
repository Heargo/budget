import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

final _refProvider = Provider<Ref>((ref) => ref);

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

  Transaction tx(String id) => Transaction(
    id: id,
    accountId: DemoData.currentAccountId,
    date: DateTime(2026, 12, 1),
    amount: const Money(-100),
    label: 'x',
    source: TransactionSource.manual,
    scheduledPaymentId: 'sp-02',
  );

  test('a failure midway writes no transaction and leaves '
      'materializedThrough unchanged', () async {
    final repo = DriftScheduledPaymentRepository(db);
    final payment = (await repo.getAll()).firstWhere((p) => p.id == 'sp-02');
    final before = (await db.select(db.transactions).get()).length;

    // The second transaction repeats the first one's id: the insert throws.
    await expectLater(
      repo.materialize(payment, [tx('dup'), tx('dup')], DateTime(2026, 12, 1)),
      throwsA(anything),
    );

    expect(await db.select(db.transactions).get(), hasLength(before));
    final after = (await repo.getAll()).firstWhere((p) => p.id == 'sp-02');
    expect(after.materializedThrough, payment.materializedThrough);
  });

  test('a transfer without a destination is skipped, the others are '
      'materialized', () async {
    final repo = DriftScheduledPaymentRepository(db);
    await repo.upsert(
      ScheduledPayment(
        id: 'sp-broken',
        accountId: DemoData.currentAccountId,
        amount: const Money(-1000),
        label: 'Broken',
        kind: ScheduledPaymentKind.transfer,
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 12, 1),
        ),
      ),
    );

    await materializeDueOccurrences(
      container.read(_refProvider),
      DateTime(2026, 12, 1),
    );

    final rows = await db.select(db.transactions).get();
    expect(rows.where((t) => t.scheduledPaymentId == 'sp-broken'), isEmpty);
    expect(rows.where((t) => t.scheduledPaymentId == 'sp-02'), hasLength(1));
    final broken = (await repo.getAll()).firstWhere((p) => p.id == 'sp-broken');
    expect(broken.materializedThrough, isNull);
  });
}
