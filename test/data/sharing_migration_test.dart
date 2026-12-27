import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v14.dart' as v14;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v14 to v15: all data is kept', () async {
    final schema = await verifier.schemaAt(14);
    final oldDb = v14.DatabaseAtV14(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO accounts (id, name, short_name, number, kind, '
      'opening_balance, sort_order, people, my_person_id) VALUES '
      "('acc-1', 'Compte joint', 'Joint', '1307', 'joint', 67890, 0, "
      '\'[{"id":"p-1","name":"Hugo"},{"id":"p-2","name":"Léa"}]\', '
      "'p-1')",
    );
    await oldDb.customStatement(
      'INSERT INTO transactions (id, account_id, date, amount, label, '
      "source, person_id) VALUES ('tx-1', 'acc-1', 1795737600, -6130, "
      "'Courses drive', 'manual', 'p-2')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 15);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final account = (await DriftAccountRepository(migrated).getById('acc-1'))!;
    expect(account.openingBalance.cents, 67890);
    expect(account.people.map((p) => p.name), ['Hugo', 'Léa']);
    expect(account.myPersonId, 'p-1');
    final transaction = (await DriftTransactionRepository(migrated)
        .getById('tx-1'))!;
    expect(transaction.amount.cents, -6130);
    expect(transaction.label, 'Courses drive');
    expect(transaction.personId, 'p-2');
    await migrated.close();
  });

  test('v14 to v15: a bank line is kept, its provenance unknown', () async {
    final schema = await verifier.schemaAt(14);
    final oldDb = v14.DatabaseAtV14(schema.newConnection());
    await oldDb.customStatement(
      'INSERT INTO accounts (id, name, short_name, number, kind, '
      'opening_balance, sort_order) VALUES '
      "('acc-1', 'Compte joint', 'Joint', '1307', 'joint', 0, 0)",
    );
    await oldDb.customStatement(
      'INSERT INTO bank_transactions (id, account_id, reference, '
      'booking_date, amount, raw_label, status) VALUES '
      "('b-1', 'acc-1', 'ref-77', 1795737600, -1280, 'CB PHARMACIE', "
      "'pending')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 15);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final line = (await DriftBankSyncRepository(migrated).pending()).single;
    expect(
      (line.reference, line.amount.cents, line.rawLabel),
      ('ref-77', -1280, 'CB PHARMACIE'),
    );
    final row = await migrated
        .customSelect('SELECT is_entry_reference FROM bank_transactions')
        .getSingle();
    expect(row.data['is_entry_reference'], isNull);
    await migrated.close();
  });
}
