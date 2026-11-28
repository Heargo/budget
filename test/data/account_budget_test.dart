import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/budget_fixtures.dart';
import '../helpers/pump_app.dart';
import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v7.dart' as v7;

void main() {
  test(
    'an account without a budget has none, one with 2 000 EUR keeps it',
    () async {
      final db = await demoDatabase();
      addTearDown(db.close);
      final repository = DriftAccountRepository(db);

      expect(
        (await repository.getById(DemoData.currentAccountId))!.monthlyBudget,
        isNull,
      );

      await setAccountBudget(db, DemoData.currentAccountId, 200000);
      final accounts = await repository.watchAll().first;
      expect(
        accounts.singleWhere((a) => a.id == 'acc-current').monthlyBudget?.cents,
        200000,
      );
      expect(
        accounts.singleWhere((a) => a.id == 'acc-joint').monthlyBudget,
        isNull,
      );

      await setAccountBudget(db, DemoData.currentAccountId, null);
      expect(
        (await repository.getById(DemoData.currentAccountId))!.monthlyBudget,
        isNull,
      );
    },
  );

  test(
    'migrates v7 to v8: existing accounts are kept without a budget',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(7);
      final oldDb = v7.DatabaseAtV7(schema.newConnection());
      await oldDb.customStatement(
        "INSERT INTO accounts (id, name, short_name, number, kind, "
        "opening_balance) VALUES ('acc-1', 'Compte courant', 'Courant', "
        "'4821', 'current', 12345)",
      );
      await oldDb.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 8);
      await db.close();

      final migrated = AppDatabase(schema.newConnection());
      final rows = await migrated
          .customSelect(
            'SELECT id, opening_balance, monthly_budget FROM accounts',
          )
          .get();
      expect(rows.single.read<String>('id'), 'acc-1');
      expect(rows.single.read<int>('opening_balance'), 12345);
      expect(rows.single.read<int?>('monthly_budget'), isNull);
      await migrated.close();
    },
  );
}
