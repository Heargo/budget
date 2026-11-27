import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/describe.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftScheduledPaymentRepository repo;

  final today = DateTime(2026, 11, 27);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DemoData.seed(db);
    repo = DriftScheduledPaymentRepository(db);
  });

  tearDown(() => db.close());

  Future<ScheduledPayment> demo(String label) async {
    final all = await repo.watchAll().first;
    return all.firstWhere((p) => p.label == label);
  }

  group('demo scheduled payments', () {
    test('there are 12 on the three accounts', () async {
      final all = await repo.watchAll().first;
      expect(all.length, 12);
      expect(
        all.where((p) => p.accountId == DemoData.currentAccountId).length,
        9,
      );
      expect(
        all.where((p) => p.accountId == DemoData.jointAccountId).length,
        2,
      );
      expect(
        all.where((p) => p.accountId == DemoData.savingsAccountId).length,
        1,
      );
    });

    test('watchAll(accountId) filters by account', () async {
      final joint = await repo
          .watchAll(accountId: DemoData.jointAccountId)
          .first;
      expect(joint.map((p) => p.label).toSet(), {
        'Panier bio',
        'Assurance habitation',
      });
    });

    test('amounts match the mockup, in cents', () async {
      const expected = {
        'Assurance auto': -5420,
        'Salaire': 265000,
        'Virement → Joint': -40000,
        'Loyer': -89000,
        'Virement → Livret A': -30000,
        'Électricité': -7800,
        'Streaming': -1349,
        'Box': -2999,
        'Mobile': -999,
        'Panier bio': -3200,
        'Assurance habitation': -2150,
        'Épargne auto': 2500,
      };
      final all = await repo.watchAll().first;
      expect(
        {for (final p in all) p.label: p.amount},
        {for (final e in expected.entries) e.key: Money(e.value)},
      );
    });

    test('days of the month of the monthly payments', () async {
      const days = {
        'Assurance auto': 30,
        'Salaire': 1,
        'Virement → Joint': 1,
        'Loyer': 2,
        'Virement → Livret A': 3,
        'Électricité': 5,
        'Streaming': 12,
        'Box': 15,
        'Mobile': 18,
      };
      for (final e in days.entries) {
        final p = await demo(e.key);
        expect(p.recurrence.start.day, e.value, reason: e.key);
      }
      final home = await demo('Assurance habitation');
      expect(home.recurrence.start.month, 12);
      expect(home.recurrence.start.day, 10);
    });

    test('frequencies match the mockup', () async {
      const presets = {
        'Assurance auto': RecurrencePreset.quarterly,
        'Salaire': RecurrencePreset.monthly,
        'Virement → Joint': RecurrencePreset.monthly,
        'Loyer': RecurrencePreset.monthly,
        'Virement → Livret A': RecurrencePreset.monthly,
        'Streaming': RecurrencePreset.monthly,
        'Box': RecurrencePreset.monthly,
        'Mobile': RecurrencePreset.monthly,
        'Panier bio': RecurrencePreset.weekly,
        'Assurance habitation': RecurrencePreset.yearly,
        'Épargne auto': RecurrencePreset.biweekly,
      };
      for (final e in presets.entries) {
        final p = await demo(e.key);
        expect(
          describe(p.recurrence, today: today).preset,
          e.value,
          reason: e.key,
        );
      }
      final power = await demo('Électricité');
      expect(
        describe(power.recurrence, today: today).preset,
        RecurrencePreset.custom(2, IntervalUnit.month),
      );
    });

    test('only the Livret A transfer ends, in June 2027', () async {
      final all = await repo.watchAll().first;
      for (final p in all) {
        if (p.label == 'Virement → Livret A') {
          final last = p.recurrence.last!;
          expect(last.year, 2027);
          expect(last.month, 6);
          expect(p.recurrence.end, isNot(const RecurrenceEnd.never()));
        } else {
          expect(
            p.recurrence.end,
            const RecurrenceEnd.never(),
            reason: p.label,
          );
        }
      }
    });

    test('next occurrences after 27 Nov 2026', () async {
      DateTime next(ScheduledPayment p) =>
          describe(p.recurrence, today: today).nextOccurrences.first;
      expect(next(await demo('Loyer')), DateTime(2026, 12, 2));
      expect(next(await demo('Salaire')), DateTime(2026, 12, 1));
      expect(next(await demo('Panier bio')), DateTime(2026, 12, 3));
      expect(next(await demo('Assurance habitation')), DateTime(2026, 12, 10));
      expect(next(await demo('Virement → Livret A')), DateTime(2026, 12, 3));
    });

    test('Panier bio falls on a Thursday', () async {
      final p = await demo('Panier bio');
      expect(p.recurrence.start.weekday, DateTime.thursday);
    });

    test('transfers target the other account, bills do not', () async {
      final toJoint = await demo('Virement → Joint');
      expect(toJoint.kind, ScheduledPaymentKind.transfer);
      expect(toJoint.accountId, DemoData.currentAccountId);
      expect(toJoint.toAccountId, DemoData.jointAccountId);
      final toSavings = await demo('Virement → Livret A');
      expect(toSavings.kind, ScheduledPaymentKind.transfer);
      expect(toSavings.toAccountId, DemoData.savingsAccountId);
      final salary = await demo('Salaire');
      expect(salary.kind, ScheduledPaymentKind.income);
      expect(salary.toAccountId, isNull);
      final rent = await demo('Loyer');
      expect(rent.toAccountId, isNull);
    });
  });

  group('round trip', () {
    ScheduledPayment payment(String id, Recurrence recurrence) =>
        ScheduledPayment(
          id: id,
          accountId: DemoData.currentAccountId,
          amount: const Money(-1250),
          categoryId: 'cat-leisure',
          label: 'Test $id',
          kind: ScheduledPaymentKind.subscription,
          recurrence: recurrence,
        );

    Future<ScheduledPayment> roundTrip(ScheduledPayment p) async {
      await repo.upsert(p);
      final all = await repo.watchAll().first;
      return all.firstWhere((x) => x.id == p.id);
    }

    test('interval and count end', () async {
      final saved = await roundTrip(
        payment(
          'sp-count',
          Recurrence(
            start: DateTime(2026, 11, 27),
            interval: const Interval(10, IntervalUnit.day),
            end: const RecurrenceEnd.count(3),
          ),
        ),
      );
      expect(saved.recurrence.start, DateTime(2026, 11, 27));
      expect(saved.recurrence.interval, const Interval(10, IntervalUnit.day));
      expect(saved.recurrence.end, const RecurrenceEnd.count(3));
      expect(saved.recurrence.last, DateTime(2026, 12, 17));
    });

    test('until end with a month unit', () async {
      final saved = await roundTrip(
        payment(
          'sp-until',
          Recurrence(
            start: DateTime(2026, 11, 27),
            interval: const Interval(2, IntervalUnit.month),
            end: RecurrenceEnd.until(DateTime(2027, 11, 27)),
          ),
        ),
      );
      expect(saved.recurrence.interval, const Interval(2, IntervalUnit.month));
      expect(saved.recurrence.end, RecurrenceEnd.until(DateTime(2027, 11, 27)));
    });

    test('never-ending weekly recurrence', () async {
      final saved = await roundTrip(
        payment(
          'sp-never',
          Recurrence(
            start: DateTime(2026, 12, 3),
            interval: const Interval(1, IntervalUnit.week),
            end: const RecurrenceEnd.never(),
          ),
        ),
      );
      expect(saved.recurrence.interval, const Interval(1, IntervalUnit.week));
      expect(saved.recurrence.end, const RecurrenceEnd.never());
      expect(saved.recurrence.last, isNull);
    });

    test('all fields, including optional ones', () async {
      final saved = await roundTrip(
        ScheduledPayment(
          id: 'sp-full',
          accountId: DemoData.currentAccountId,
          amount: const Money(-1250),
          categoryId: 'cat-leisure',
          label: 'Complet',
          kind: ScheduledPaymentKind.transfer,
          recurrence: RecurrencePreset.monthly.toRecurrence(
            start: DateTime(2026, 12, 5),
          ),
          toAccountId: DemoData.savingsAccountId,
        ),
      );
      expect(saved.accountId, DemoData.currentAccountId);
      expect(saved.amount, const Money(-1250));
      expect(saved.categoryId, 'cat-leisure');
      expect(saved.label, 'Complet');
      expect(saved.kind, ScheduledPaymentKind.transfer);
      expect(saved.toAccountId, DemoData.savingsAccountId);
    });

    test('upsert replaces an existing payment', () async {
      final base = payment(
        'sp-edit',
        RecurrencePreset.monthly.toRecurrence(start: DateTime(2026, 12, 5)),
      );
      await repo.upsert(base);
      await repo.upsert(
        ScheduledPayment(
          id: 'sp-edit',
          accountId: DemoData.currentAccountId,
          amount: const Money(-999),
          label: 'Renommé',
          kind: ScheduledPaymentKind.bill,
          recurrence: base.recurrence,
        ),
      );
      final all = await repo.watchAll().first;
      expect(all.length, 13);
      final edited = all.firstWhere((p) => p.id == 'sp-edit');
      expect(edited.label, 'Renommé');
      expect(edited.amount, const Money(-999));
      expect(edited.categoryId, isNull);
    });

    test('watchAll emits after a write', () async {
      final counts = <int>[];
      final sub = repo.watchAll().listen((l) => counts.add(l.length));
      await pumpEventQueue();
      await repo.upsert(
        payment(
          'sp-new',
          RecurrencePreset.weekly.toRecurrence(start: DateTime(2026, 12, 3)),
        ),
      );
      await pumpEventQueue();
      expect(counts.last, 13);
      await sub.cancel();
    });
  });
}
