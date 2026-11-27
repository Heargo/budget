import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/data/repositories/drift_settings_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftCategoryRepository categories;
  late DriftTransactionRepository transactions;
  late DriftSettingsRepository settings;

  final novemberStart = DateTime(2026, 11, 1);
  final decemberStart = DateTime(2026, 12, 1);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await DemoData.seed(db);
    accounts = DriftAccountRepository(db);
    categories = DriftCategoryRepository(db);
    transactions = DriftTransactionRepository(db);
    settings = DriftSettingsRepository(db);
  });

  tearDown(() => db.close());

  group('demo data', () {
    test('has the three accounts of the mockup', () async {
      final all = await accounts.watchAll().first;
      expect(all.map((a) => a.id).toSet(), {
        DemoData.currentAccountId,
        DemoData.jointAccountId,
        DemoData.savingsAccountId,
      });
      final current = all.firstWhere((a) => a.id == DemoData.currentAccountId);
      expect(current.name, 'Compte courant');
      expect(current.number, '4821');
      expect(current.kind, AccountKind.current);
    });

    test('has 8 expense and 3 income categories with budgets', () async {
      final all = await categories.watchAll().first;
      final expenses = all.where((c) => c.type == CategoryType.expense);
      final incomes = all.where((c) => c.type == CategoryType.income);
      expect(expenses.length, 8);
      expect(incomes.length, 3);
      final groceries = expenses.firstWhere((c) => c.name == 'Courses');
      expect(groceries.monthlyBudget, const Money(65000));
    });

    test('current balances match the mockup', () async {
      expect(
        await accounts.watchBalance(DemoData.currentAccountId).first,
        const Money(214862),
      );
      expect(
        await accounts.watchBalance(DemoData.jointAccountId).first,
        const Money(96410),
      );
      expect(
        await accounts.watchBalance(DemoData.savingsAccountId).first,
        const Money(842000),
      );
    });

    test('November expenses over all accounts total 2 042,57 €', () async {
      final total = await transactions
          .watchExpenseTotal(from: novemberStart, to: decemberStart)
          .first;
      expect(total, const Money(204257));
    });

    test('November expenses of the current account total 1 732,27 €', () async {
      final total = await transactions
          .watchExpenseTotal(
            from: novemberStart,
            to: decemberStart,
            accountId: DemoData.currentAccountId,
          )
          .first;
      expect(total, const Money(173227));
    });

    test('latest operations include Boulangerie (manual) and Carrefour City '
        '(matched)', () async {
      final all = await transactions
          .watchAll(from: novemberStart, to: decemberStart)
          .first;
      final bakery = all.firstWhere((t) => t.label == 'Boulangerie');
      expect(bakery.amount, const Money(-420));
      expect(bakery.date, DateTime(2026, 11, 27));
      expect(bakery.source, TransactionSource.manual);
      final carrefour = all.firstWhere((t) => t.label == 'Carrefour City');
      expect(carrefour.amount, const Money(-2340));
      expect(carrefour.date, DateTime(2026, 11, 26));
      expect(carrefour.source, TransactionSource.matched);
    });

    test('same date: the most recently added comes first', () async {
      await transactions.add(
        Transaction(
          id: 'aaa-added-last',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 27),
          amount: const Money(-100),
          label: 'Added last',
          source: TransactionSource.manual,
        ),
      );
      final all = await transactions.watchAll().first;
      expect(all.take(2).map((t) => t.label), ['Added last', 'Boulangerie']);
    });

    test('watchAll is sorted newest first', () async {
      final all = await transactions.watchAll().first;
      expect(all.first.label, 'Boulangerie');
    });
  });

  group('transfers', () {
    Future<void> transfer() => transactions.addTransfer(
      transferId: 'tr-1',
      fromTransactionId: 'tx-out',
      toTransactionId: 'tx-in',
      fromAccountId: DemoData.currentAccountId,
      toAccountId: DemoData.savingsAccountId,
      amount: const Money(10000),
      date: DateTime(2026, 11, 27),
      label: 'Virement épargne',
    );

    test(
      'creates two opposite transactions with the same transferId',
      () async {
        await transfer();
        final all = await transactions.watchAll().first;
        final pair = all.where((t) => t.transferId == 'tr-1').toList();
        expect(pair.length, 2);
        final out = pair.firstWhere((t) => t.id == 'tx-out');
        final inn = pair.firstWhere((t) => t.id == 'tx-in');
        expect(out.accountId, DemoData.currentAccountId);
        expect(out.amount, const Money(-10000));
        expect(inn.accountId, DemoData.savingsAccountId);
        expect(inn.amount, const Money(10000));
      },
    );

    test('is not counted as an expense', () async {
      await transfer();
      final total = await transactions
          .watchExpenseTotal(from: novemberStart, to: decemberStart)
          .first;
      expect(total, const Money(204257));
    });

    test('moves money between balances', () async {
      await transfer();
      expect(
        await accounts.watchBalance(DemoData.currentAccountId).first,
        const Money(204862),
      );
      expect(
        await accounts.watchBalance(DemoData.savingsAccountId).first,
        const Money(852000),
      );
    });
  });

  group('watch streams emit after a write', () {
    test('transactions and balance', () async {
      final lists = <int>[];
      final balances = <Money>[];
      final totals = <Money>[];
      final subs = [
        transactions.watchAll().listen((l) => lists.add(l.length)),
        accounts.watchBalance(DemoData.currentAccountId).listen(balances.add),
        transactions
            .watchExpenseTotal(from: novemberStart, to: decemberStart)
            .listen(totals.add),
      ];
      await pumpEventQueue();
      final before = lists.last;

      await transactions.add(
        Transaction(
          id: 'tx-new',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 27),
          amount: const Money(-1000),
          label: 'Café',
          source: TransactionSource.manual,
        ),
      );
      await pumpEventQueue();

      expect(lists.last, before + 1);
      expect(balances.last, const Money(213862));
      expect(totals.last, const Money(205257));
      for (final s in subs) {
        await s.cancel();
      }
    });

    test('accounts', () async {
      final counts = <int>[];
      final sub = accounts.watchAll().listen((l) => counts.add(l.length));
      await pumpEventQueue();
      await accounts.add(
        const Account(
          id: 'acc-new',
          name: 'Compte pro',
          shortName: 'Pro',
          number: '1111',
          kind: AccountKind.current,
          colorRef: ColorRef.palette(3),
          openingBalance: Money(0),
        ),
      );
      await pumpEventQueue();
      expect(counts.last, 4);
      await sub.cancel();
    });

    test('categories keep a custom colour', () async {
      final names = <List<String>>[];
      final sub = categories.watchAll().listen(
        (l) => names.add(l.map((c) => c.name).toList()),
      );
      await pumpEventQueue();
      await categories.upsert(
        const Category(
          id: 'cat-new',
          type: CategoryType.expense,
          name: 'Animaux',
          iconId: 'paw',
          colorRef: ColorRef.custom(0xFF112233),
          archived: false,
        ),
      );
      await pumpEventQueue();
      expect(names.last, contains('Animaux'));
      final saved = (await categories.watchAll().first).firstWhere(
        (c) => c.id == 'cat-new',
      );
      expect(saved.colorRef, const ColorRef.custom(0xFF112233));
      expect(saved.monthlyBudget, isNull);
      await sub.cancel();
    });

    test('settings', () async {
      final values = <String?>[];
      final sub = settings.watch('theme').listen(values.add);
      await pumpEventQueue();
      expect(values.last, isNull);
      await settings.set('theme', 'ocean');
      await pumpEventQueue();
      expect(values.last, 'ocean');
      await sub.cancel();
    });
  });
}
