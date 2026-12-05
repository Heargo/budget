import 'package:budget/data/db/database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v11.dart' as v11;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrating from v11 deletes the "paid in cash" marks and keeps the '
      'balance gap items and the learned rules', () async {
    final schema = await verifier.schemaAt(11);
    final oldDb = v11.DatabaseAtV11(schema.newConnection());
    await oldDb.customStatement(
      "INSERT INTO accounts (id, name, short_name, number, kind, "
      "opening_balance, sort_order) VALUES ('acc-a', 'Alpha', 'Alpha', "
      "'0001', 'current', 100, 0)",
    );
    await oldDb.customStatement(
      "INSERT INTO reconciliation_items (key, kind, manual_id, status, "
      "decision) VALUES ('missing:man-hair', 'missing', 'man-hair', "
      "'resolved', 'paidInCash')",
    );
    await oldDb.customStatement(
      "INSERT INTO reconciliation_items (key, kind, bank_id, candidate_ids, "
      "status) VALUES ('gap:acc-a', 'gap', 'acc-a', '10000,12000', 'open')",
    );
    await oldDb.customStatement(
      "INSERT INTO learned_rules (pattern, category_id) VALUES "
      "('CB SNCF*', 'cat-transport')",
    );
    await oldDb.close();

    // Opening the database runs the migration up to the current version.
    final migrated = AppDatabase(schema.newConnection());
    final items = await migrated.select(migrated.reconciliationItems).get();
    expect(items.where((i) => i.decision == 'paidInCash'), isEmpty);
    expect(items.map((i) => i.key), contains('gap:acc-a'));
    final rules = await migrated.select(migrated.learnedRules).get();
    expect(rules.single.pattern, 'CB SNCF*');
    await migrated.close();
  });
}
