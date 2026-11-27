import 'package:drift/drift.dart';

import '../../domain/model/account.dart';
import '../../domain/model/category.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/model/scheduled_payment.dart';
import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../../domain/recurrence/recurrence.dart';
import '../db/database.dart';
import '../repositories/drift_account_repository.dart';
import '../repositories/drift_category_repository.dart';
import '../repositories/drift_scheduled_payment_repository.dart';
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
    await _seedScheduledPayments(db);
  }

  static Future<void> _seedScheduledPayments(AppDatabase db) async {
    final repo = DriftScheduledPaymentRepository(db);
    const bill = ScheduledPaymentKind.bill;
    const sub = ScheduledPaymentKind.subscription;
    const transfer = ScheduledPaymentKind.transfer;
    const income = ScheduledPaymentKind.income;
    // (id, account, label, cents, category, kind, preset, start, end, toAccount)
    final rows =
        <
          (
            String,
            String,
            String,
            int,
            String?,
            ScheduledPaymentKind,
            RecurrencePreset,
            DateTime,
            RecurrenceEnd,
            String?,
          )
        >[
          (
            'sp-01',
            currentAccountId,
            'Assurance auto',
            -5420,
            'transport',
            bill,
            RecurrencePreset.quarterly,
            DateTime(2026, 11, 30),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-02',
            currentAccountId,
            'Salaire',
            265000,
            'salary',
            income,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 1),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-03',
            currentAccountId,
            'Virement → Joint',
            -40000,
            null,
            transfer,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 1),
            const RecurrenceEnd.never(),
            jointAccountId,
          ),
          (
            'sp-04',
            currentAccountId,
            'Loyer',
            -89000,
            'housing',
            bill,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 2),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-05',
            currentAccountId,
            'Virement → Livret A',
            -30000,
            null,
            transfer,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 3),
            RecurrenceEnd.until(DateTime(2027, 6, 3)),
            savingsAccountId,
          ),
          (
            'sp-06',
            currentAccountId,
            'Électricité',
            -7800,
            'housing',
            bill,
            RecurrencePreset.custom(2, IntervalUnit.month),
            DateTime(2026, 12, 5),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-07',
            currentAccountId,
            'Streaming',
            -1349,
            'subscriptions',
            sub,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 12),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-08',
            currentAccountId,
            'Box',
            -2999,
            'subscriptions',
            sub,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 15),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-09',
            currentAccountId,
            'Mobile',
            -999,
            'subscriptions',
            sub,
            RecurrencePreset.monthly,
            DateTime(2026, 12, 18),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-10',
            jointAccountId,
            'Panier bio',
            -3200,
            'groceries',
            bill,
            RecurrencePreset.weekly,
            DateTime(2026, 12, 3),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-11',
            jointAccountId,
            'Assurance habitation',
            -2150,
            'housing',
            bill,
            RecurrencePreset.yearly,
            DateTime(2026, 12, 10),
            const RecurrenceEnd.never(),
            null,
          ),
          (
            'sp-12',
            savingsAccountId,
            'Épargne auto',
            2500,
            null,
            income,
            RecurrencePreset.biweekly,
            DateTime(2026, 12, 4),
            const RecurrenceEnd.never(),
            null,
          ),
        ];
    for (final (
          id,
          account,
          label,
          cents,
          category,
          kind,
          preset,
          start,
          end,
          to,
        )
        in rows) {
      await repo.upsert(
        ScheduledPayment(
          id: id,
          accountId: account,
          amount: Money(cents),
          categoryId: category == null ? null : 'cat-$category',
          label: label,
          kind: kind,
          recurrence: preset.toRecurrence(start: start, end: end),
          toAccountId: to,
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
