import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/joint_fixtures.dart';
import '../helpers/pump_app.dart';

void main() {
  late AppDatabase db;

  setUp(() async => db = await demoDatabase());
  tearDown(() => db.close());

  test('the account repository keeps the two persons and « Moi »', () async {
    await setJointPeople(db);

    final repository = DriftAccountRepository(db);
    final joint = (await repository.getById(DemoData.jointAccountId))!;
    expect(joint.people.map((p) => (p.id, p.name)), [
      ('person-hugo', 'Hugo'),
      ('person-lea', 'Léa'),
    ]);
    expect(joint.myPersonId, 'person-hugo');
    final current = (await repository.getById(DemoData.currentAccountId))!;
    expect(current.people, isEmpty);
    expect(current.myPersonId, isNull);
  });

  test('the transaction repository keeps the person of an entry', () async {
    final repository = DriftTransactionRepository(db);
    await repository.add(
      Transaction(
        id: 'tx-who',
        accountId: DemoData.jointAccountId,
        date: DateTime(2026, 11, 27),
        amount: const Money(-1250),
        label: 'Marché',
        source: TransactionSource.manual,
        personId: 'person-lea',
      ),
    );

    expect((await repository.getById('tx-who'))!.personId, 'person-lea');
    expect((await repository.getById('tx-20'))!.personId, isNull);
  });

  test('the scheduled payment repository keeps the person', () async {
    final repository = DriftScheduledPaymentRepository(db);
    final basket = (await repository.getAll()).firstWhere(
      (p) => p.id == 'sp-10',
    );
    await repository.upsert(
      ScheduledPayment(
        id: basket.id,
        accountId: basket.accountId,
        amount: basket.amount,
        categoryId: basket.categoryId,
        label: basket.label,
        kind: basket.kind,
        recurrence: basket.recurrence,
        personId: 'person-lea',
      ),
    );

    final all = await repository.getAll();
    expect(all.firstWhere((p) => p.id == 'sp-10').personId, 'person-lea');
    expect(all.firstWhere((p) => p.id == 'sp-11').personId, isNull);
  });
}
