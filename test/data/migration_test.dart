import 'package:budget/data/db/database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;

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
    await verifier.migrateAndValidate(db, 2);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final accounts = await migrated.select(migrated.accounts).get();
    expect(accounts.single.id, 'acc-1');
    expect(accounts.single.openingBalance, 12345);
    expect(await migrated.select(migrated.scheduledPayments).get(), isEmpty);
    await migrated.close();
  });
}
