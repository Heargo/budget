import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/drift.dart' show Value;

/// Sets (or clears, with null) the monthly budget of account [id].
Future<void> setAccountBudget(AppDatabase db, String id, int? cents) async {
  final repository = DriftAccountRepository(db);
  final a = (await repository.getById(id))!;
  await repository.update(
    Account(
      id: a.id,
      name: a.name,
      shortName: a.shortName,
      number: a.number,
      kind: a.kind,
      colorRef: a.colorRef,
      openingBalance: a.openingBalance,
      bankAccountUid: a.bankAccountUid,
      monthlyBudget: cents == null ? null : Money(cents),
    ),
  );
}

/// Removes the monthly budget of the categories [ids].
Future<void> clearCategoryBudgets(AppDatabase db, List<String> ids) async {
  for (final id in ids) {
    await (db.update(db.categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(monthlyBudget: Value(null)),
    );
  }
}
