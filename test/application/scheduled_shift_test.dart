import 'dart:convert';

import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;

  ProviderContainer containerAt(DateTime now, [AppDatabase? database]) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database ?? db),
        clockProvider.overrideWithValue(FixedClock(now)),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() async {
    db = await demoDatabase();
    addTearDown(db.close);
  });

  Ref ref(ProviderContainer c) => c.read(useCaseRefProvider);

  DriftScheduledPaymentRepository repo() => DriftScheduledPaymentRepository(db);

  Future<ScheduledPayment> payment(String id) async =>
      (await repo().getAll()).firstWhere((p) => p.id == id);

  Future<List<TransactionRow>> rowsOf(String id) async =>
      (await db.select(db.transactions).get())
          .where((t) => t.scheduledPaymentId == id)
          .toList();

  ({DateTime from, DateTime to}) rentShift() =>
      (from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 9));

  Future<void> shiftRent(ProviderContainer c) async {
    final p = await payment('sp-04');
    await updateScheduledPayment(ref(c), p.copyWith(shift: rentShift()));
  }

  group('persistence', () {
    test('updateScheduledPayment stores the shift: Loyer is next due on '
        '9 Dec, its recurrence still starts on 2 Dec', () async {
      final c = containerAt(testNow);

      await shiftRent(c);

      final p = await payment('sp-04');
      expect(p.shift, rentShift());
      expect(p.nextDue, DateTime(2026, 12, 9));
      expect(p.recurrence.start, DateTime(2026, 12, 2));
      expect(p.recurrence.occurrence(1), DateTime(2027, 1, 2));
    });

    test('the shift survives a payment already materialized once (anchor '
        'stored)', () async {
      final c = containerAt(testNow);
      await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));

      await shiftRent(c);

      final p = await payment('sp-04');
      expect(p.shift, rentShift());
      expect(p.nextDue, DateTime(2026, 12, 9));
      expect(p.recurrence.start, DateTime(2026, 12, 2));
    });

    test('other payments have no shift', () async {
      final all = await repo().getAll();

      expect(all.every((p) => p.shift == null), isTrue);
    });

    test('replacing the payment without shift clears it', () async {
      final c = containerAt(testNow);
      await shiftRent(c);

      await updateScheduledPayment(
        ref(c),
        (await payment('sp-04')).copyWith(clearShift: true),
      );

      expect((await payment('sp-04')).shift, isNull);
      expect((await payment('sp-04')).nextDue, DateTime(2026, 12, 2));
    });
  });

  group('materializeDueOccurrences', () {
    test('on 9 Dec a Loyer -890 EUR dated 9 Dec is created once, the shift '
        'is cleared and the next due date is 2 Jan', () async {
      final c = containerAt(testNow);
      await shiftRent(c);
      await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));
      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 2));
      expect(await rowsOf('sp-04'), isEmpty);

      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 9));
      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 9));
      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 10));

      final rows = await rowsOf('sp-04');
      expect(rows, hasLength(1));
      expect(rows.single.date, DateTime(2026, 12, 9));
      expect(rows.single.amount, -89000);
      expect(rows.single.label, 'Loyer');
      final p = await payment('sp-04');
      expect(p.shift, isNull);
      expect(p.nextDue, DateTime(2027, 1, 2));
    });

    test('on 2 Dec, the original date, nothing is created and the shift '
        'stays', () async {
      final c = containerAt(testNow);
      await shiftRent(c);
      await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));

      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 2));

      expect(await rowsOf('sp-04'), isEmpty);
      expect((await payment('sp-04')).shift, rentShift());
    });

    test('opening the app late (12 Dec) still creates the 9 Dec Loyer, once, '
        'and the 2 Jan one is not early', () async {
      final c = containerAt(testNow);
      await shiftRent(c);
      await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));

      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 12));

      final rows = await rowsOf('sp-04');
      expect(rows.map((r) => r.date), [DateTime(2026, 12, 9)]);
      expect((await payment('sp-04')).nextDue, DateTime(2027, 1, 2));
    });

    test('the January due date is not moved: on 2 Jan a second Loyer is '
        'created', () async {
      final c = containerAt(testNow);
      await shiftRent(c);
      await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));
      await materializeDueOccurrences(ref(c), DateTime(2026, 12, 9));

      await materializeDueOccurrences(ref(c), DateTime(2027, 1, 2));

      final rows = await rowsOf('sp-04');
      expect(rows.map((r) => r.date).toSet(), {
        DateTime(2026, 12, 9),
        DateTime(2027, 1, 2),
      });
    });

    test(
      'a shifted transfer creates its debit and credit on the new date',
      () async {
        final c = containerAt(testNow);
        final p = await payment('sp-03');
        await updateScheduledPayment(
          ref(c),
          p.copyWith(
            shift: (from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 8)),
          ),
        );
        await materializeDueOccurrences(ref(c), DateTime(2026, 11, 27));
        await materializeDueOccurrences(ref(c), DateTime(2026, 12, 1));
        expect(await rowsOf('sp-03'), isEmpty);

        await materializeDueOccurrences(ref(c), DateTime(2026, 12, 8));

        final rows = await rowsOf('sp-03');
        expect(rows, hasLength(2));
        expect(rows.map((r) => r.date).toSet(), {DateTime(2026, 12, 8)});
        expect(rows.map((r) => r.amount).toSet(), {-40000, 40000});
      },
    );
  });

  group('pause', () {
    test(
      'a paused payment ignores its shift: nothing created on 9 Dec',
      () async {
        final c = containerAt(testNow);
        await shiftRent(c);
        await setScheduledPaymentActive(ref(c), 'sp-04', false);
        await materializeDueOccurrences(ref(c), DateTime(2026, 12, 9));

        expect(await rowsOf('sp-04'), isEmpty);
      },
    );

    test('reactivated on 12 Dec, after the shifted date: nothing caught up '
        'and the shift is cleared', () async {
      await shiftRent(containerAt(testNow));
      await setScheduledPaymentActive(
        ref(containerAt(testNow)),
        'sp-04',
        false,
      );
      final later = containerAt(DateTime(2026, 12, 12, 9));

      await setScheduledPaymentActive(ref(later), 'sp-04', true);
      await materializeDueOccurrences(ref(later), DateTime(2026, 12, 12));

      final p = await payment('sp-04');
      expect(p.shift, isNull);
      expect(await rowsOf('sp-04'), isEmpty);
      expect(p.nextDue, DateTime(2027, 1, 2));
    });

    test(
      'reactivated on 5 Dec, before the shifted date: the shift is kept',
      () async {
        await shiftRent(containerAt(testNow));
        await setScheduledPaymentActive(
          ref(containerAt(testNow)),
          'sp-04',
          false,
        );
        final later = containerAt(DateTime(2026, 12, 5, 9));

        await setScheduledPaymentActive(ref(later), 'sp-04', true);

        expect((await payment('sp-04')).shift, rentShift());
      },
    );
  });

  group('shifted transfer forecast', () {
    test('the debit and the credit of Virement → Joint move to 8 Dec on '
        'both accounts', () async {
      final c = containerAt(testNow);
      final p = await payment('sp-03');
      await updateScheduledPayment(
        ref(c),
        p.copyWith(
          shift: (from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 8)),
        ),
      );
      final fresh = containerAt(testNow);

      Future<List<DateTime>> datesOf(String account, int cents) async {
        final provider = balanceForecastProvider(account);
        fresh.listen(provider, (_, _) {});
        final f = await fresh.read(provider.future);
        return [
          for (final e in f.forecast.events)
            if (e.amount == Money(cents)) e.date,
        ];
      }

      expect(await datesOf(DemoData.currentAccountId, -40000), [
        DateTime(2026, 12, 8),
      ]);
      expect(await datesOf(DemoData.jointAccountId, 40000), [
        DateTime(2026, 12, 8),
      ]);
    });
  });

  group('backup', () {
    Future<String> export(ProviderContainer c) async =>
        BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider)));

    test('export then restore keeps the shift', () async {
      await shiftRent(containerAt(testNow));
      final exported = await export(containerAt(testNow));
      final json = jsonDecode(exported) as Map<String, dynamic>;
      final rent = (json['scheduledPayments'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .firstWhere((p) => p['id'] == 'sp-04');
      expect(rent['shiftFrom'], '2026-12-02');
      expect(rent['shiftTo'], '2026-12-09');
      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final other = containerAt(testNow, empty);

      await restoreBackup(
        other.read(useCaseRefProvider),
        BackupCodec.decode(exported),
      );

      final restored = (await DriftScheduledPaymentRepository(
        empty,
      ).getAll()).firstWhere((p) => p.id == 'sp-04');
      expect(restored.shift, rentShift());
      expect(restored.nextDue, DateTime(2026, 12, 9));
      expect(await export(other), exported);
    });

    test('a backup without the shift fields restores without shift', () async {
      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);

      await restoreBackup(
        containerAt(testNow, empty).read(useCaseRefProvider),
        BackupCodec.decode(backupV1Json()),
      );

      final restored = await DriftScheduledPaymentRepository(empty).getAll();
      expect(restored, hasLength(12));
      expect(restored.every((p) => p.shift == null), isTrue);
    });
  });
}
