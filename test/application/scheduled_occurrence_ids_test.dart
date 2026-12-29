import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _materialize = Provider(
  (ref) =>
      (DateTime day) => materializeDueOccurrences(ref, day),
);

/// The operations a fresh database creates on [today] for one payment, due
/// every week from 30 November.
Future<List<Transaction>> _run(
  DateTime today, {
  String id = 'sp-1',
  bool transfer = false,
  ({DateTime from, DateTime to})? shift,
}) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final c = ProviderContainer(
    overrides: [databaseProvider.overrideWithValue(db)],
  );
  addTearDown(c.dispose);
  for (final account in ['acc-1', 'acc-2']) {
    await c
        .read(accountRepositoryProvider)
        .add(
          Account(
            id: account,
            name: account,
            shortName: account,
            number: '0000',
            kind: AccountKind.current,
            colorRef: const ColorRef.palette(0),
            openingBalance: const Money(0),
          ),
        );
  }
  await c
      .read(scheduledPaymentRepositoryProvider)
      .upsert(
        ScheduledPayment(
          id: id,
          accountId: 'acc-1',
          toAccountId: transfer ? 'acc-2' : null,
          amount: const Money(-3200),
          label: 'Panier',
          kind: transfer
              ? ScheduledPaymentKind.transfer
              : ScheduledPaymentKind.bill,
          recurrence: Recurrence(
            start: DateTime(2026, 11, 30),
            interval: const Interval(1, IntervalUnit.week),
            end: const RecurrenceEnd.never(),
          ),
          shift: shift,
        ),
      );
  await c.read(_materialize)(today);
  return c.read(transactionRepositoryProvider).watchAll().first;
}

final _v5 = matches(
  RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-5[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
    r'[0-9a-f]{12}$',
  ),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test(
    'the id of an occurrence is a UUID v5 of the payment and its due date',
    () async {
      final first = (await _run(DateTime(2026, 11, 30))).single.id;

      expect(first, _v5);
      expect((await _run(DateTime(2026, 11, 30))).single.id, first);
      expect(
        (await _run(DateTime(2026, 11, 30), id: 'sp-2')).single.id,
        isNot(first),
      );
      expect((await _run(DateTime(2026, 12, 7))).single.id, isNot(first));
    },
  );

  test('a shifted occurrence keeps the id of its original due date', () async {
    final onTime = (await _run(DateTime(2026, 11, 30))).single.id;

    final moved = (await _run(
      DateTime(2026, 12, 2),
      shift: (from: DateTime(2026, 11, 30), to: DateTime(2026, 12, 2)),
    )).single;

    expect(moved.date, DateTime(2026, 12, 2));
    expect(moved.id, onTime);
  });

  test('both movements of a transfer, and their transferId, are '
      'deterministic', () async {
    final first = await _run(DateTime(2026, 11, 30), transfer: true);
    final second = await _run(DateTime(2026, 11, 30), transfer: true);

    Set<(String, String, String?)> ids(List<Transaction> list) => {
      for (final t in list) (t.accountId, t.id, t.transferId),
    };
    expect(ids(second), ids(first));
    expect(first.map((t) => t.id).toSet(), hasLength(2));
    expect(first.map((t) => t.transferId).toSet(), hasLength(1));
  });
}
