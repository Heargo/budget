import 'dart:convert';

import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart' show useCaseRefProvider;
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/joint_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  ProviderContainer containerOn(AppDatabase database) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 27, 10)),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<String> export(ProviderContainer c) async =>
      BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider)));

  Future<void> restore(ProviderContainer c, String json) =>
      restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(json));

  /// The demo with persons on the joint account, on tx-20 and on sp-10.
  Future<AppDatabase> jointDatabase() async {
    final db = await demoDatabase();
    addTearDown(db.close);
    await setJointPeople(db);
    await setPersonOf(db, 'tx-20', lea.id);
    final payments = DriftScheduledPaymentRepository(db);
    final basket = (await payments.getAll()).firstWhere((p) => p.id == 'sp-10');
    await payments.upsert(
      ScheduledPayment(
        id: basket.id,
        accountId: basket.accountId,
        amount: basket.amount,
        categoryId: basket.categoryId,
        label: basket.label,
        kind: basket.kind,
        recurrence: basket.recurrence,
        personId: hugo.id,
      ),
    );
    return db;
  }

  test('the export writes personId only where there is one, and nothing new '
      'on an account without persons', () async {
    final db = await jointDatabase();

    final json =
        jsonDecode(await export(containerOn(db))) as Map<String, dynamic>;

    expect(json['version'], 1);
    Map<String, Map<String, dynamic>> byId(String section) => {
      for (final e in json[section] as List<dynamic>)
        (e as Map<String, dynamic>)['id'] as String: e,
    };
    final transactions = byId('transactions');
    expect(transactions['tx-20']!['personId'], 'person-lea');
    expect(transactions['tx-10']!.containsKey('personId'), isFalse);
    final scheduled = byId('scheduledPayments');
    expect(scheduled['sp-10']!['personId'], 'person-hugo');
    expect(scheduled['sp-11']!.containsKey('personId'), isFalse);
    expect(byId('accounts')['acc-current']!.keys, [
      'id',
      'name',
      'shortName',
      'number',
      'kind',
      'color',
      'openingBalanceCents',
      'bankAccountUid',
    ]);
  });

  test('export then restore keeps names, « Moi » and the persons of '
      'operations and scheduled payments', () async {
    final exported = await export(containerOn(await jointDatabase()));
    final empty = AppDatabase(NativeDatabase.memory());
    addTearDown(empty.close);
    final other = containerOn(empty);

    await restore(other, exported);

    final joint = (await DriftAccountRepository(empty)
        .getById(DemoData.jointAccountId))!;
    expect(joint.people.map((p) => (p.id, p.name)), [
      ('person-hugo', 'Hugo'),
      ('person-lea', 'Léa'),
    ]);
    expect(joint.myPersonId, 'person-hugo');
    final transactions = DriftTransactionRepository(empty);
    expect((await transactions.getById('tx-20'))!.personId, 'person-lea');
    final payments = await DriftScheduledPaymentRepository(empty).getAll();
    expect(payments.firstWhere((p) => p.id == 'sp-10').personId, 'person-hugo');
    expect(await export(other), exported);
  });

  test('a backup from before the persons restores, without any person on '
      'the operations', () async {
    final db = await jointDatabase();

    await restore(containerOn(db), backupV1Json());

    final transactions = DriftTransactionRepository(db);
    expect((await transactions.getById('tx-20'))!.personId, isNull);
    final payments = await DriftScheduledPaymentRepository(db).getAll();
    expect(payments.every((p) => p.personId == null), isTrue);
  });
}
