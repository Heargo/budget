import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v13.dart' as v13;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v13 to v14: all data is kept, a joint account gets two '
      'persons without name, nothing else gets a person', () async {
    final schema = await verifier.schemaAt(13);
    final oldDb = v13.DatabaseAtV13(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO accounts (id, name, short_name, number, kind, '
      "opening_balance, sort_order) VALUES ('acc-1', 'Compte courant', "
      "'Courant', '4821', 'current', 12345, 0), ('acc-2', 'Compte joint', "
      "'Joint', '1307', 'joint', 67890, 1)",
    );
    await oldDb.customStatement(
      'INSERT INTO transactions (id, account_id, date, amount, label, '
      "source) VALUES ('tx-1', 'acc-2', 1795737600, -6130, 'Courses drive', "
      "'manual')",
    );
    await oldDb.customStatement(
      'INSERT INTO scheduled_payments (id, account_id, amount, label, kind, '
      'start_date, interval_n, interval_unit, end_kind) VALUES '
      "('sp-1', 'acc-2', -3200, 'Panier bio', 'bill', 1798329600, 1, "
      "'week', 'never')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final accounts = DriftAccountRepository(migrated);
    final current = (await accounts.getById('acc-1'))!;
    expect(current.openingBalance.cents, 12345);
    expect(current.people, isEmpty);
    final joint = (await accounts.getById('acc-2'))!;
    expect(joint.name, 'Compte joint');
    expect(joint.openingBalance.cents, 67890);
    expect(joint.people.map((p) => p.name), ['', '']);
    expect(joint.people.map((p) => p.id).toSet(), hasLength(2));
    expect(joint.people.map((p) => p.id), contains(joint.myPersonId));
    final transaction = (await DriftTransactionRepository(migrated)
        .getById('tx-1'))!;
    expect(transaction.amount.cents, -6130);
    expect(transaction.label, 'Courses drive');
    expect(transaction.personId, isNull);
    final payment = (await DriftScheduledPaymentRepository(
      migrated,
    ).getAll()).single;
    expect(payment.amount.cents, -3200);
    expect(payment.personId, isNull);
    await migrated.close();
  });
}
