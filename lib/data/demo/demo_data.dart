import 'package:drift/drift.dart';

import '../../domain/model/account.dart';
import '../../domain/model/category.dart';
import '../../domain/model/color_ref.dart';
import '../../domain/model/scheduled_payment.dart';
import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import '../../domain/recurrence/recurrence.dart';
import '../db/database.dart';
import '../repositories/drift_account_repository.dart';
import '../repositories/drift_bank_sync_repository.dart';
import '../repositories/drift_category_repository.dart';
import '../repositories/drift_scheduled_payment_repository.dart';
import '../repositories/drift_transaction_repository.dart';

/// The mockup's data set (accounts, categories, November 2026 operations).
abstract final class DemoData {
  static const currentAccountId = 'acc-current';
  static const jointAccountId = 'acc-joint';
  static const savingsAccountId = 'acc-savings';

  /// BANK_HIST of the mockup: what the simulated bank holds, 14 lines
  /// (27 Nov 2026 is the day of the mockup).
  static final bankHistory = [
    for (final (ref, account, day, cents, label) in const [
      ('demo-k1', currentAccountId, 27, -6700, 'CB SNCF CONNECT PARIS'),
      ('demo-k2', currentAccountId, 27, -1099, 'PAYPAL *SPOTIFY 35314'),
      ('demo-k3', currentAccountId, 26, -2340, 'CB CARREFOUR CITY 25/11'),
      ('demo-k4', currentAccountId, 26, -5400, 'CB SUMUP *LE PETIT BIS'),
      ('demo-k5', jointAccountId, 25, -1280, 'CB PHARMACIE DU MARCHE'),
      ('demo-k6', currentAccountId, 25, 1850, 'VIR CPAM PARIS REMB SOINS'),
      ('demo-k7', jointAccountId, 24, -2100, 'CB PATHE BEAUGRENELLE'),
      ('demo-k8', currentAccountId, 23, -30000, 'VIR SEPA LIVRET A'),
      ('demo-k9', currentAccountId, 23, -3875, 'CB MONOPRIX 0412'),
      ('demo-k10', jointAccountId, 22, -6130, 'CB LECLERC DRIVE'),
      ('demo-k11', currentAccountId, 8, -8640, 'PRLV NAVIGO ANNUEL'),
      ('demo-k12', currentAccountId, 3, -89000, 'PRLV SEPA LOYER SCI'),
      ('demo-k13', currentAccountId, 2, -2990, 'PRLV BASIC FIT FRANCE'),
      ('demo-k14', currentAccountId, 1, 265000, 'VIR SEPA SALAIRE ACME'),
      // The older operations of source bank, each carried by its line. The
      // first one, booked on 30 Oct (day -1 of November), makes the history
      // start before Salle de sport (31 Oct), which the bank does not find.
      ('demo-k15', currentAccountId, -1, -24605, 'CB AUCHAN'),
      ('demo-k16', currentAccountId, 10, -6220, 'CB TOTAL ENERGIES'),
      ('demo-k17', currentAccountId, 12, -13930, 'CB RESTAURANTS'),
      ('demo-k18', currentAccountId, 15, -9600, 'CB CINEMA CONCERT'),
      ('demo-k19', currentAccountId, 17, -4798, 'PRLV ABONNEMENTS'),
      ('demo-k20', currentAccountId, 20, -4200, 'CB PHARMACIE'),
      ('demo-k21', jointAccountId, 6, -15320, 'CB COURSES DU MOIS'),
      ('demo-k22', jointAccountId, 14, -6200, 'CB RESTAURANT'),
    ])
      BankTransaction(
        reference: ref,
        accountId: account,
        bookingDate: DateTime(2026, 11, day),
        amount: Money(cents),
        rawLabel: label,
      ),
  ];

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
        openingBalance: Money(154229),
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
        openingBalance: Money(812000),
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

    // (id, account, date, cents, category, label, source, bank reference)
    const m = TransactionSource.manual;
    const b = TransactionSource.bank;
    const x = TransactionSource.matched;
    final rows =
        <
          (
            String,
            String,
            DateTime,
            int,
            String,
            String,
            TransactionSource,
            String?,
          )
        >[
          (
            'tx-01',
            currentAccountId,
            DateTime(2026, 11, 1),
            265000,
            'salary',
            'Salaire',
            b,
            'demo-k14',
          ),
          (
            'tx-02',
            currentAccountId,
            DateTime(2026, 11, 3),
            -89000,
            'housing',
            'Loyer',
            b,
            'demo-k12',
          ),
          (
            'tx-03',
            currentAccountId,
            DateTime(2026, 11, 5),
            -24605,
            'groceries',
            'Auchan',
            b,
            'demo-k15',
          ),
          (
            'tx-04',
            currentAccountId,
            DateTime(2026, 11, 8),
            -8640,
            'transport',
            'Navigo',
            b,
            'demo-k11',
          ),
          (
            'tx-04b',
            currentAccountId,
            DateTime(2026, 11, 10),
            -6220,
            'transport',
            'Essence',
            b,
            'demo-k16',
          ),
          (
            'tx-05',
            currentAccountId,
            DateTime(2026, 11, 12),
            -13930,
            'restaurants',
            'Restaurants',
            b,
            'demo-k17',
          ),
          (
            'tx-06',
            currentAccountId,
            DateTime(2026, 11, 15),
            -9600,
            'leisure',
            'Cinéma et concert',
            b,
            'demo-k18',
          ),
          (
            'tx-07',
            currentAccountId,
            DateTime(2026, 11, 17),
            -4798,
            'subscriptions',
            'Abonnements',
            b,
            'demo-k19',
          ),
          (
            'tx-08',
            currentAccountId,
            DateTime(2026, 11, 20),
            -4200,
            'health',
            'Pharmacie',
            b,
            'demo-k20',
          ),
          (
            'tx-09',
            currentAccountId,
            DateTime(2026, 11, 26),
            -2340,
            'groceries',
            'Carrefour City',
            x,
            'demo-k3',
          ),
          (
            'tx-10',
            currentAccountId,
            DateTime(2026, 11, 27),
            -420,
            'groceries',
            'Boulangerie',
            m,
            null,
          ),
          (
            'tx-15',
            currentAccountId,
            DateTime(2026, 11, 26),
            -4500,
            'restaurants',
            'Le Petit Bistrot',
            m,
            null,
          ),
          (
            'tx-16',
            currentAccountId,
            DateTime(2026, 11, 25),
            -1099,
            'subscriptions',
            'Spotify',
            m,
            null,
          ),
          (
            'tx-17',
            currentAccountId,
            DateTime(2026, 11, 25),
            1850,
            'refund',
            'Remboursement santé',
            b,
            'demo-k6',
          ),
          (
            'tx-18',
            currentAccountId,
            DateTime(2026, 11, 21),
            -3875,
            'groceries',
            'Monoprix',
            m,
            null,
          ),
          (
            'tx-19',
            currentAccountId,
            DateTime(2026, 10, 31),
            -2990,
            'leisure',
            'Salle de sport',
            m,
            null,
          ),
          (
            'tx-11',
            jointAccountId,
            DateTime(2026, 11, 6),
            -15320,
            'groceries',
            'Courses du mois',
            b,
            'demo-k21',
          ),
          (
            'tx-12',
            jointAccountId,
            DateTime(2026, 11, 14),
            -6200,
            'restaurants',
            'Restaurant',
            b,
            'demo-k22',
          ),
          (
            'tx-13',
            jointAccountId,
            DateTime(2026, 11, 23),
            -2100,
            'leisure',
            'Cinéma',
            x,
            'demo-k7',
          ),
          (
            'tx-14',
            jointAccountId,
            DateTime(2026, 11, 25),
            -1280,
            'health',
            'Pharmacie du Marché',
            b,
            'demo-k5',
          ),
          (
            'tx-20',
            jointAccountId,
            DateTime(2026, 11, 17),
            -6130,
            'groceries',
            'Courses drive',
            m,
            null,
          ),
        ];
    for (final (id, account, date, cents, category, label, source, ref)
        in rows) {
      await transactions.add(
        Transaction(
          id: id,
          accountId: account,
          date: date,
          amount: Money(cents),
          categoryId: 'cat-$category',
          label: label,
          source: source,
          bankReference: ref,
        ),
      );
    }
    // The transfer to the Livret A, carried by its bank transaction k8.
    await transactions.addTransfer(
      transferId: 'tr-01',
      fromTransactionId: 'tx-21',
      toTransactionId: 'tx-21b',
      fromAccountId: currentAccountId,
      toAccountId: savingsAccountId,
      amount: const Money(30000),
      date: DateTime(2026, 11, 23),
      label: 'Virement → Livret A',
    );
    final leg = (await transactions.getById('tx-21'))!;
    await transactions.update(
      Transaction(
        id: leg.id,
        accountId: leg.accountId,
        date: leg.date,
        amount: leg.amount,
        categoryId: leg.categoryId,
        label: leg.label,
        source: TransactionSource.bank,
        transferId: leg.transferId,
        bankReference: 'demo-k8',
      ),
    );
    final sync = DriftBankSyncRepository(db);
    await sync.importNew(bankHistory);
    // The demo's history is already handled: a sync of the demo only
    // proposes what the simulated bank adds to it.
    for (final bank in bankHistory) {
      await sync.settle(bank);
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
