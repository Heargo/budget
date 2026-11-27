import 'package:drift/drift.dart';

import '../../domain/model/account.dart';
import '../../domain/model/category.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../db/database.dart';
import '../repositories/drift_account_repository.dart';
import '../repositories/drift_category_repository.dart';
import '../repositories/drift_transaction_repository.dart';

/// The mockup's data set (accounts, categories, November 2026 operations).
abstract final class DemoData {
  static const currentAccountId = 'acc-current';
  static const jointAccountId = 'acc-joint';
  static const savingsAccountId = 'acc-savings';

  static Future<void> seed(AppDatabase db) async {
    final accounts = DriftAccountRepository(db);
    final categories = DriftCategoryRepository(db);
    final transactions = DriftTransactionRepository(db);

    // Opening balances are chosen so current balances match the mockup.
    await accounts.add(
      const Account(
        id: currentAccountId,
        name: 'Compte courant',
        shortName: 'Courant',
        number: '4821',
        kind: AccountKind.current,
        colorRef: ColorRef.palette(0),
        openingBalance: Money(148089),
      ),
    );
    await accounts.add(
      const Account(
        id: jointAccountId,
        name: 'Compte joint',
        shortName: 'Joint',
        number: '1307',
        kind: AccountKind.joint,
        colorRef: ColorRef.palette(1),
        openingBalance: Money(127440),
      ),
    );
    await accounts.add(
      const Account(
        id: savingsAccountId,
        name: 'Livret A',
        shortName: 'Livret',
        number: '0954',
        kind: AccountKind.savings,
        colorRef: ColorRef.palette(2),
        openingBalance: Money(842000),
      ),
    );

    const expenses = [
      ('groceries', 'Courses', 'cart', 65000),
      ('housing', 'Logement', 'home', 90000),
      ('transport', 'Transport', 'car', 20000),
      ('restaurants', 'Restaurants', 'fork', 25000),
      ('leisure', 'Loisirs', 'ticket', 20000),
      ('subscriptions', 'Abonnements', 'repeat', 7000),
      ('health', 'Santé', 'heart', 8000),
      ('misc', 'Divers', 'dots', 10000),
    ];
    for (var i = 0; i < expenses.length; i++) {
      final (id, name, icon, budget) = expenses[i];
      await categories.upsert(
        Category(
          id: 'cat-$id',
          type: CategoryType.expense,
          name: name,
          iconId: icon,
          colorRef: ColorRef.palette(i),
          monthlyBudget: Money(budget),
          archived: false,
        ),
      );
    }
    const incomes = [
      ('salary', 'Salaire', 'wallet'),
      ('refund', 'Remboursement', 'undo'),
      ('other-income', 'Autre revenu', 'plus'),
    ];
    for (var i = 0; i < incomes.length; i++) {
      final (id, name, icon) = incomes[i];
      await categories.upsert(
        Category(
          id: 'cat-$id',
          type: CategoryType.income,
          name: name,
          iconId: icon,
          colorRef: ColorRef.palette(i),
          archived: false,
        ),
      );
    }

    // (id, account, day, cents, category, label, source)
    const m = TransactionSource.manual;
    const b = TransactionSource.bank;
    const x = TransactionSource.matched;
    const rows = [
      ('tx-01', currentAccountId, 2, 240000, 'salary', 'Salaire', b),
      ('tx-02', currentAccountId, 3, -89000, 'housing', 'Loyer', b),
      ('tx-03', currentAccountId, 5, -28480, 'groceries', 'Auchan', b),
      ('tx-04', currentAccountId, 8, -14860, 'transport', 'Navigo', b),
      ('tx-05', currentAccountId, 12, -18430, 'restaurants', 'Restaurants', b),
      ('tx-06', currentAccountId, 15, -9600, 'leisure', 'Cinéma et concert', b),
      ('tx-07', currentAccountId, 17, -5897, 'subscriptions', 'Abonnements', b),
      ('tx-08', currentAccountId, 20, -4200, 'health', 'Pharmacie', b),
      ('tx-09', currentAccountId, 26, -2340, 'groceries', 'Carrefour City', x),
      ('tx-10', currentAccountId, 27, -420, 'groceries', 'Boulangerie', m),
      ('tx-11', jointAccountId, 6, -21450, 'groceries', 'Courses du mois', b),
      ('tx-12', jointAccountId, 14, -6200, 'restaurants', 'Restaurant', b),
      ('tx-13', jointAccountId, 18, -2100, 'leisure', 'Loisirs', b),
      ('tx-14', jointAccountId, 22, -1280, 'health', 'Pharmacie', b),
    ];
    for (final (id, account, day, cents, category, label, source) in rows) {
      await transactions.add(
        Transaction(
          id: id,
          accountId: account,
          date: DateTime(2026, 11, day),
          amount: Money(cents),
          categoryId: 'cat-$category',
          label: label,
          source: source,
        ),
      );
    }
  }

  /// Whether the database holds no account yet.
  static Future<bool> isEmpty(AppDatabase db) async {
    final count = db.accounts.id.count();
    final row = await (db.selectOnly(
      db.accounts,
    )..addColumns([count])).getSingle();
    return (row.read(count) ?? 0) == 0;
  }
}
