import 'dart:io';

import 'package:budget/application/categories.dart';
import 'package:budget/application/forecast.dart';
import 'package:budget/application/import.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/import/legacy_backup_reader.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

// sample.mmbackup, by hand (see test/fixtures/legacy/build_sample.py), today
// being 2026-11-27:
// - r1 "Loyer test" (title Loyer): monthly from 2026-01-05, no end, enabled,
//   -650,00, account "Principal", category "Deplacements". Next due 2026-12-05.
// - r2 "Prime" (empty text, so the title): every quarter from 2026-03-01 to
//   2027-12-31, disabled, +120,00, account "Livret Test", category "Paie".
//   Due 2026-12-01, 2027-03-01 ... 2027-12-01, nothing after.
// - r3 is a simple reminder and r4 a removed payment: never imported.
// - the demo has 19 operations and the import adds 7 (the L02 count): 23.
const _operationsAfterImport = 14 + 5 + 4;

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
    addTearDown(container.dispose);
  });

  tearDown(() => db.close());

  Future<LegacyImportPreview> preview() => previewLegacyImport(
    container.read(useCaseRefProvider),
    readLegacyBackup(
      File('test/fixtures/legacy/sample.mmbackup').readAsBytesSync(),
    ),
  );

  Future<ImportResult> apply({bool includeDisabled = false}) async =>
      applyLegacyImport(
        container.read(useCaseRefProvider),
        await preview(),
        LegacyImportChoices(includeDisabledScheduled: includeDisabled),
      );

  Future<List<ScheduledPayment>> imported() async => [
    for (final p
        in await container.read(scheduledPaymentRepositoryProvider).getAll())
      if (p.id.startsWith('imp-mm-')) p,
  ];

  Future<ScheduledPayment> payment(String id) async =>
      (await imported()).singleWhere((p) => p.id == id);

  Future<String> accountId(String name) async =>
      (await container.read(accountRepositoryProvider).watchAll().first)
          .singleWhere((a) => a.name == name)
          .id;

  Future<String> categoryId(String name) async =>
      (await container.read(categoryRepositoryProvider).watchAll().first)
          .singleWhere((c) => c.name == name)
          .id;

  test('previewLegacyImport counts the payments to import: the enabled ones, '
      'or all of them with includeDisabled', () async {
    final p = await preview();

    expect(p.scheduledCount(), 1);
    expect(p.scheduledCount(includeDisabled: true), 2);
  });

  test('by default only the enabled payment is imported, with the id '
      'imp-mm-<uid>', () async {
    await apply();

    expect((await imported()).map((p) => p.id), ['imp-mm-r1']);
  });

  test('the monthly payment: label, signed amount, monthly recurrence from '
      'its start without end, matched account and category', () async {
    await apply();

    final loyer = await payment('imp-mm-r1');
    expect(loyer.label, 'Loyer test');
    expect(loyer.amount, const Money(-65000));
    expect(loyer.kind, ScheduledPaymentKind.bill);
    expect(loyer.recurrence.start, DateTime(2026, 1, 5));
    expect(loyer.recurrence.interval, const Interval(1, IntervalUnit.month));
    expect(loyer.recurrence.end, const RecurrenceEnd.never());
    expect(loyer.accountId, await accountId('Principal'));
    expect(loyer.categoryId, await categoryId('Deplacements'));
  });

  test('the monthly payment is next due on 5 Dec 2026', () async {
    await apply();

    expect((await payment('imp-mm-r1')).nextDue, DateTime(2026, 12, 5));
  });

  test('a payment matched to an existing account and category uses their '
      'ids', () async {
    final p = await preview();
    await applyLegacyImport(
      container.read(useCaseRefProvider),
      p,
      const LegacyImportChoices(
        accounts: {'Principal': 'acc-current'},
        categories: {'Deplacements': 'cat-transport'},
      ),
    );

    final loyer = await payment('imp-mm-r1');
    expect(loyer.accountId, 'acc-current');
    expect(loyer.categoryId, 'cat-transport');
  });

  test('with includeDisabled the quarterly income is imported too: title as '
      'label, every 3 months, until 31 Dec 2027, on its account and '
      'category', () async {
    await apply(includeDisabled: true);

    expect((await imported()).map((p) => p.id).toList()..sort(), [
      'imp-mm-r1',
      'imp-mm-r2',
    ]);
    final prime = await payment('imp-mm-r2');
    expect(prime.label, 'Prime');
    expect(prime.amount, const Money(12000));
    expect(prime.kind, ScheduledPaymentKind.income);
    expect(prime.recurrence.start, DateTime(2026, 3, 1));
    expect(prime.recurrence.interval, const Interval(3, IntervalUnit.month));
    expect(prime.recurrence.end, RecurrenceEnd.until(DateTime(2027, 12, 31)));
    expect(prime.accountId, await accountId('Livret Test'));
    expect(prime.categoryId, await categoryId('Paie'));
  });

  test('the quarterly payment falls every 3 months, next due 1 Dec 2026, '
      'and stops after its end date', () async {
    await apply(includeDisabled: true);

    final prime = await payment('imp-mm-r2');
    expect(prime.nextDue, DateTime(2026, 12, 1));
    final dates = prime.recurrence.occurrences(
      from: DateTime(2026, 11, 28),
      to: DateTime(2030, 1, 1),
    );
    expect(dates, [
      DateTime(2026, 12, 1),
      DateTime(2027, 3, 1),
      DateTime(2027, 6, 1),
      DateTime(2027, 9, 1),
      DateTime(2027, 12, 1),
    ]);
  });

  test('the import creates no operation for a payment, even once the launch '
      'materialization has run', () async {
    await apply(includeDisabled: true);

    await container.read(launchMaterializationProvider.future);

    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(_operationsAfterImport));
    expect(rows.where((t) => t.scheduledPaymentId != null), isEmpty);
    expect(rows.where((t) => t.label == 'Loyer test'), isEmpty);
    expect((await payment('imp-mm-r1')).nextDue, DateTime(2026, 12, 5));
  });

  test('importing the backup again does not recreate a payment already '
      'imported', () async {
    final repository = container.read(scheduledPaymentRepositoryProvider);
    final demo = (await repository.getAll()).length;
    await apply();
    await apply();

    expect((await imported()).map((p) => p.id), ['imp-mm-r1']);
    expect(await repository.getAll(), hasLength(demo + 1));
  });

  test('a second import with the disabled ones adds only the missing '
      'payment', () async {
    await apply();
    await apply(includeDisabled: true);
    await apply(includeDisabled: true);

    expect((await imported()).map((p) => p.id).toList()..sort(), [
      'imp-mm-r1',
      'imp-mm-r2',
    ]);
  });

  test('the balance forecast of the account counts the imported payment: '
      '-650,00 on 5 Dec', () async {
    await apply();
    final principal = await accountId('Principal');
    container.read(includeVariableProvider.notifier).set(false);
    container.listen(balanceForecastProvider(principal), (_, _) {});

    final result = await container.read(
      balanceForecastProvider(principal).future,
    );

    final events = result.forecast.events;
    expect(events, hasLength(1));
    expect(events.single.date, DateTime(2026, 12, 5));
    expect(events.single.amount, const Money(-65000));
    // 1 234,56 € in the old app, minus the rent, 30 days from 27 Nov.
    expect(result.forecast.points.first.balance, const Money(123456));
    expect(result.forecast.points.last.balance, const Money(123456 - 65000));
  });
}
