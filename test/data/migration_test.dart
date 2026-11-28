import 'package:budget/data/db/database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;
import 'generated_migrations/schema_v5.dart' as v5;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v1 to v2 and creates scheduled_payments', () async {
    final schema = await verifier.schemaAt(1);
    final oldDb = v1.DatabaseAtV1(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance) VALUES ('acc-1', 'Compte courant', 'Courant', "
      "'4821', 'current', 12345)",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final accounts = await migrated.select(migrated.accounts).get();
    expect(accounts.single.id, 'acc-1');
    expect(accounts.single.openingBalance, 12345);
    expect(await migrated.select(migrated.scheduledPayments).get(), isEmpty);
    await migrated.close();
  });

  test('migrates v2 to v3 and adds the materialization columns', () async {
    final schema = await verifier.schemaAt(2);
    final oldDb = v2.DatabaseAtV2(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance) VALUES ('acc-1', 'Compte courant', 'Courant', "
      "'4821', 'current', 12345)",
    );
    await oldDb.customStatement(
      "INSERT INTO scheduled_payments (id, account_id, amount, label, kind, "
      "start_date, interval_n, interval_unit, end_kind) VALUES ('sp-1', "
      "'acc-1', -999, 'Loyer', 'bill', 1798329600, 1, 'month', 'never')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final payment =
        (await migrated.select(migrated.scheduledPayments).get()).single;
    expect(payment.id, 'sp-1');
    expect(payment.materializedThrough, isNull);
    expect(payment.anchorDate, isNull);
    await migrated.close();
  });

  test('migrates v5 to v6: existing scheduled payments are kept, all '
      'active', () async {
    final schema = await verifier.schemaAt(5);
    final oldDb = v5.DatabaseAtV5(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance) VALUES ('acc-1', 'Compte courant', 'Courant', "
      "'4821', 'current', 12345)",
    );
    await oldDb.customStatement(
      "INSERT INTO scheduled_payments (id, account_id, amount, label, kind, "
      "start_date, interval_n, interval_unit, end_kind) VALUES ('sp-1', "
      "'acc-1', -89000, 'Loyer', 'bill', 1798329600, 1, 'month', 'never'), "
      "('sp-2', 'acc-1', 265000, 'Salaire', 'income', 1798329600, 1, "
      "'month', 'never')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 6);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final rows = await migrated.select(migrated.scheduledPayments).get();
    expect(rows.map((p) => p.id).toSet(), {'sp-1', 'sp-2'});
    expect(rows.firstWhere((p) => p.id == 'sp-1').amount, -89000);
    expect(rows.every((p) => p.active), isTrue);
    await migrated.close();
  });
}
