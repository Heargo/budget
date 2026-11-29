import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/domain/model/category.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v8.dart' as v8;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('migrates v8 to v9: accounts and categories keep the order they had '
      '(insertion order)', () async {
    final schema = await verifier.schemaAt(8);
    final oldDb = v8.DatabaseAtV8(schema.newConnection());
    // Ids deliberately not alphabetical: the old order is insertion order.
    for (final (id, name) in [
      ('acc-z', 'Zeta'),
      ('acc-a', 'Alpha'),
      ('acc-m', 'Mu'),
    ]) {
      await oldDb.customStatement(
        "INSERT INTO accounts (id, name, short_name, number, kind, "
        "opening_balance) VALUES ('$id', '$name', '$name', '0001', "
        "'current', 100)",
      );
    }
    for (final (id, type) in [
      ('cat-b', 'expense'),
      ('cat-z', 'income'),
      ('cat-a', 'expense'),
      ('cat-c', 'income'),
    ]) {
      await oldDb.customStatement(
        "INSERT INTO categories (id, type, name, icon_id) VALUES "
        "('$id', '$type', '$id', 'dots')",
      );
    }
    await oldDb.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 9);
    await db.close();

    final migrated = AppDatabase(schema.newConnection());
    final accounts = await DriftAccountRepository(migrated).watchAll().first;
    expect(accounts.map((a) => a.id).toList(), ['acc-z', 'acc-a', 'acc-m']);
    final categories = await DriftCategoryRepository(migrated).watchAll().first;
    expect(
      categories
          .where((c) => c.type == CategoryType.expense)
          .map((c) => c.id)
          .toList(),
      ['cat-b', 'cat-a'],
    );
    expect(
      categories
          .where((c) => c.type == CategoryType.income)
          .map((c) => c.id)
          .toList(),
      ['cat-z', 'cat-c'],
    );
    await migrated.close();
  });
}
