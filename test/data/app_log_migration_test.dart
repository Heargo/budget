import 'package:budget/application/app_log.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v9.dart' as v9;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test(
    'migrates v9 to v10: data is kept and the journal table works',
    () async {
      final schema = await verifier.schemaAt(9);
      final oldDb = v9.DatabaseAtV9(schema.newConnection());
      await oldDb.customStatement(
        "INSERT INTO accounts (id, name, short_name, number, kind, "
        "opening_balance, sort_order) VALUES ('acc-a', 'Alpha', 'Alpha', "
        "'0001', 'current', 100, 0)",
      );
      await oldDb.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 10);
      await db.close();

      final migrated = AppDatabase(schema.newConnection());
      final accounts = await DriftAccountRepository(migrated).watchAll().first;
      expect(accounts.map((a) => a.id).toList(), ['acc-a']);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(migrated),
          clockProvider.overrideWithValue(
            FixedClock(DateTime(2026, 11, 27, 10)),
          ),
        ],
      );
      final log = container.read(appLogProvider);
      await log.info(LogCategory.app, 'after migration');
      expect((await log.entries()).single.message, 'after migration');
      container.dispose();
      await migrated.close();
    },
  );
}
