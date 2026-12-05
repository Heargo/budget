import 'package:budget/data/db/database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v10.dart' as v10;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v10 to v11: ignored bank transactions come back pending, '
      'the others keep their status', () async {
    final schema = await verifier.schemaAt(10);
    final oldDb = v10.DatabaseAtV10(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance, sort_order) VALUES ('acc-a', 'Alpha', 'Alpha', "
      "'0001', 'current', 100, 0)",
    );
    for (final (ref, status) in [
      ('r-ignored', 'ignored'),
      ('r-done', 'done'),
      ('r-pending', 'pending'),
    ]) {
      await oldDb.customStatement(
        "INSERT INTO bank_transactions (id, account_id, reference, "
        "booking_date, amount, raw_label, status) VALUES "
        "('acc-a|$ref', 'acc-a', '$ref', 1795000000, -500, 'CB $ref', "
        "'$status')",
      );
    }
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 11);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final rows = {
      for (final r in await migrated.select(migrated.bankTransactions).get())
        r.reference: r.status,
    };
    expect(rows, {
      'r-ignored': 'pending',
      'r-done': 'done',
      'r-pending': 'pending',
    });
    await migrated.close();
  });
}
