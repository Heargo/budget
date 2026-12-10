import 'package:budget/data/db/database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v12.dart' as v12;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v12 to v13: existing scheduled payments are kept, without '
      'shift', () async {
    final schema = await verifier.schemaAt(12);
    final oldDb = v12.DatabaseAtV12(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance, sort_order) VALUES ('acc-1', 'Compte courant', "
      "'Courant', '4821', 'current', 12345, 0)",
    );
    await oldDb.customStatement(
      "INSERT INTO scheduled_payments (id, account_id, amount, label, kind, "
      "start_date, interval_n, interval_unit, end_kind) VALUES ('sp-1', "
      "'acc-1', -89000, 'Loyer', 'bill', 1798329600, 1, 'month', 'never')",
    );
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 13);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final payment =
        (await migrated.select(migrated.scheduledPayments).get()).single;
    expect(payment.id, 'sp-1');
    expect(payment.amount, -89000);
    expect(payment.shiftFrom, isNull);
    expect(payment.shiftTo, isNull);
    await migrated.close();
  });
}
