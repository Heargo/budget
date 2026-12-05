import 'dart:io';

import 'package:budget/application/categories.dart';
import 'package:budget/application/import.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/import/legacy_backup_reader.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/import/legacy_backup.dart';
import 'package:budget/domain/import/spreadsheet_parser.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

// sample.mmbackup, by hand (see test/fixtures/legacy/build_sample.py):
// - operations: 4 expenses (t1 -12,50 Marche, t2 -45,00 Plein, t4 -8,00
//   Snack on the savings account, t5 -9,99 Divers without category), 1 income
//   (t3 +2 000,00), 2 transfers (tr1 100,00 "Epargne", tr2 50,00), 1 rejected
//   (USD); 2 regular payments; period 2026-10-15 to 2026-11-20.
// - "main" is named "Principal": it moves -1 250 -4 500 +200 000 -999 -10 000
//   -5 000 = +178 251 cents; account_balance 123 456, so opening -54 795.
// - "Livret Test" (piggy_bank) moves -800 +10 000 +5 000 = +14 200; balance
//   15 000, so opening +800.
// - "Vieux compte" is inactive without any operation: not proposed.
// - the demo has none of these account or category names.
const _principalBalance = 123456;
const _principalMoves = 178251;

LegacyBackup _sample() => readLegacyBackup(
  File('test/fixtures/legacy/sample.mmbackup').readAsBytesSync(),
);

/// A backup with one archived category and one uncategorised operation.
LegacyBackup _archivedCategoryBackup() => LegacyBackup(
  accounts: const [
    LegacyAccount(
      uid: 'a1',
      name: 'Compte X',
      colorArgb: 0xFF2196F3,
      balance: 5000,
      isSavings: false,
      isActive: true,
      isArchived: false,
      icon: 'wallet',
    ),
  ],
  categories: const [
    LegacyCategory(
      uid: 'c1',
      name: 'Vieille',
      isIncome: false,
      icon: 'home',
      colorArgb: 0xFF9E9E9E,
      monthlyLimit: null,
      isArchived: true,
    ),
  ],
  entries: [
    LegacyEntry(
      id: 'imp-mm-e1',
      date: DateTime(2026, 11, 2),
      accountUid: 'a1',
      categoryUid: 'c1',
      amount: -300,
      comment: 'Vieille chose',
    ),
  ],
  transfers: const [],
  scheduled: const [],
  errors: const [],
);

/// The same operations as t1 (expense), t3 (income) and tr1 (transfer) of
/// the sample, as a spreadsheet import would have written them.
SpreadsheetImport _spreadsheetOfSameRows() => SpreadsheetImport(
  expenses: [
    ImportedEntry(
      id: 'imp-0000000000000001',
      sheet: 'Dépenses',
      date: DateTime(2026, 11, 3),
      account: 'Principal',
      category: 'Nourriture',
      amount: -1250,
      comment: 'Marche',
    ),
  ],
  incomes: [
    ImportedEntry(
      id: 'imp-0000000000000002',
      sheet: 'Revenus',
      date: DateTime(2026, 11, 1),
      account: 'Principal',
      category: 'Paie',
      amount: 200000,
      comment: 'Paie de novembre',
    ),
  ],
  transfers: [
    ImportedTransfer(
      id: 'imp-0000000000000003',
      date: DateTime(2026, 11, 5),
      from: 'Principal',
      to: 'Livret Test',
      amount: 10000,
      comment: 'Epargne',
    ),
  ],
  accounts: const {'Principal': 3, 'Livret Test': 1},
  categories: const {'Nourriture': 1, 'Paie': 1},
  from: DateTime(2026, 11, 1),
  to: DateTime(2026, 11, 5),
  errors: const [],
);

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await demoDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    addTearDown(container.dispose);
  });

  tearDown(() => db.close());

  Future<LegacyImportPreview> preview([LegacyBackup? backup]) =>
      previewLegacyImport(
        container.read(useCaseRefProvider),
        backup ?? _sample(),
      );

  Future<ImportResult> apply(
    LegacyImportPreview p, [
    LegacyImportChoices choices = const LegacyImportChoices(),
  ]) => applyLegacyImport(container.read(useCaseRefProvider), p, choices);

  Future<List<Transaction>> all() =>
      container.read(transactionRepositoryProvider).watchAll().first;

  Future<List<Account>> accounts() =>
      container.read(accountRepositoryProvider).watchAll().first;

  Future<List<Category>> categories() =>
      container.read(categoryRepositoryProvider).watchAll().first;

  Future<Account> account(String name) async =>
      (await accounts()).singleWhere((a) => a.name == name);

  Future<Money> balance(String id) =>
      container.read(accountRepositoryProvider).watchBalance(id).first;

  test('previewLegacyImport counts the operations, the regular payments, the '
      'uncategorised and the rejected rows, and gives the period', () async {
    final p = await preview();

    expect(p.expenses, 4);
    expect(p.incomes, 1);
    expect(p.transfers, 2);
    expect(p.scheduled, 2);
    expect(p.uncategorized, 1);
    expect(p.rejected, 1);
    expect(p.from, DateTime(2026, 10, 15));
    expect(p.to, DateTime(2026, 11, 20));
    expect(p.alreadyImported, 0);
  });

  test('previewLegacyImport proposes new accounts and categories, without '
      'the inactive account that has no operation', () async {
    final p = await preview();

    expect(
      p.accountMatches.keys,
      unorderedEquals(['Principal', 'Livret Test']),
    );
    expect(p.accountMatches['Principal'], isNull);
    expect(p.accountMatches['Livret Test'], isNull);
    expect(
      p.categoryMatches.keys,
      unorderedEquals(['Nourriture', 'Deplacements', 'Paie']),
    );
    expect(p.categoryMatches.values, everyElement(isNull));
  });

  test('previewLegacyImport matches names without case or accents', () async {
    final p = await preview(
      LegacyBackup(
        accounts: const [
          LegacyAccount(
            uid: 'a1',
            name: 'COMPTE COURANT',
            colorArgb: 0xFF2196F3,
            balance: 0,
            isSavings: false,
            isActive: true,
            isArchived: false,
            icon: 'wallet',
          ),
        ],
        categories: const [
          LegacyCategory(
            uid: 'c1',
            name: 'sante',
            isIncome: false,
            icon: 'heart',
            colorArgb: 0xFFF44336,
            monthlyLimit: null,
            isArchived: false,
          ),
        ],
        entries: [
          LegacyEntry(
            id: 'imp-mm-e1',
            date: DateTime(2026, 11, 2),
            accountUid: 'a1',
            categoryUid: 'c1',
            amount: -100,
            comment: 'x',
          ),
        ],
        transfers: const [],
        scheduled: const [],
        errors: const [],
      ),
    );

    expect(p.accountMatches['COMPTE COURANT'], DemoData.currentAccountId);
    expect(p.categoryMatches['sante'], 'cat-health');
  });

  test('applyLegacyImport writes the operations with imp-mm ids and source '
      'imported; transfers get :out and :in legs', () async {
    final result = await apply(await preview());

    expect(result.imported, 7);
    final txs = await all();
    expect(txs, hasLength(23 + 5 + 4));
    final t1 = txs.singleWhere((t) => t.id == 'imp-mm-t1');
    expect(t1.amount, const Money(-1250));
    expect(t1.date, DateTime(2026, 11, 3));
    expect(t1.label, 'Marche');
    expect(t1.source, TransactionSource.imported);
    expect(t1.categoryId, isNotNull);
    expect(
      txs.singleWhere((t) => t.id == 'imp-mm-t3').amount,
      const Money(200000),
    );
    final out = txs.singleWhere((t) => t.id == 'imp-mm-tr1:out');
    final inn = txs.singleWhere((t) => t.id == 'imp-mm-tr1:in');
    expect(out.amount, const Money(-10000));
    expect(inn.amount, const Money(10000));
    expect(out.transferId, inn.transferId);
    expect(out.transferId, isNotNull);
    expect(out.accountId, (await account('Principal')).id);
    expect(inn.accountId, (await account('Livret Test')).id);
    expect(out.source, TransactionSource.imported);
  });

  test('an operation without category is imported without category', () async {
    await apply(await preview());

    final t5 = (await all()).singleWhere((t) => t.id == 'imp-mm-t5');
    expect(t5.categoryId, isNull);
    expect(t5.amount, const Money(-999));
  });

  test('a second import adds nothing: no operation, account or category, '
      'and the preview counts 7 already imported', () async {
    await apply(await preview());
    final txCount = (await all()).length;

    final again = await preview();
    expect(again.alreadyImported, 7);
    final result = await apply(again);

    expect(result.imported, 0);
    expect(await all(), hasLength(txCount));
    expect(await accounts(), hasLength(5));
    expect(await categories(), hasLength(11 + 3));
  });

  test('no duplicate after a spreadsheet import of the same rows: a '
      'later backup adds only the operations the spreadsheet lacked', () async {
    final ref = container.read(useCaseRefProvider);
    final sheet = await previewImport(ref, _spreadsheetOfSameRows());
    final done = await applyImport(ref, sheet, const ImportChoices());
    expect(done.imported, 3);

    final p = await preview();
    expect(p.alreadyImported, 3);
    final result = await apply(p);

    expect(result.imported, 4);
    final txs = await all();
    expect(txs.where((t) => t.label == 'Marche'), hasLength(1));
    expect(txs.where((t) => t.label == 'Paie de novembre'), hasLength(1));
    expect(txs.where((t) => t.label == 'Epargne'), hasLength(2));
    expect(txs, hasLength(23 + 4 + 5));
    expect(txs.any((t) => t.id == 'imp-mm-t1'), isFalse);
    expect(txs.any((t) => t.id == 'imp-mm-t2'), isTrue);
    expect(txs.any((t) => t.id == 'imp-mm-tr2:out'), isTrue);
    expect(await accounts(), hasLength(5));
  });

  test('a created account ends with exactly the balance of the old app, '
      'through its opening balance', () async {
    await apply(await preview());

    final principal = await account('Principal');
    expect(principal.openingBalance, const Money(-54795));
    expect(await balance(principal.id), const Money(_principalBalance));
    final livret = await account('Livret Test');
    expect(livret.openingBalance, const Money(800));
    expect(await balance(livret.id), const Money(15000));
  });

  test(
    'created accounts take the colour, and the kind from the icon',
    () async {
      await apply(await preview());

      final principal = await account('Principal');
      expect(principal.colorRef, const ColorRef.custom(0xFF2196F3));
      expect(principal.kind, AccountKind.current);
      final livret = await account('Livret Test');
      expect(livret.colorRef, const ColorRef.custom(0xFF4CAF50));
      expect(livret.kind, AccountKind.savings);
    },
  );

  test('the inactive account without operation is not created', () async {
    await apply(await preview());

    expect((await accounts()).where((a) => a.name == 'Vieux compte'), isEmpty);
    expect(await accounts(), hasLength(5));
  });

  test('a created category has the budget, colour, icon and type of the old '
      'one', () async {
    await apply(await preview());

    final cats = await categories();
    final food = cats.singleWhere((c) => c.name == 'Nourriture');
    expect(food.type, CategoryType.expense);
    expect(food.monthlyBudget, const Money(25000));
    expect(food.colorRef, const ColorRef.custom(0xFFF44336));
    expect(food.iconId, 'courses');
    expect(food.archived, isFalse);
    final move = cats.singleWhere((c) => c.name == 'Deplacements');
    expect(move.monthlyBudget, isNull);
    expect(move.iconId, 'transport');
    expect(move.colorRef, const ColorRef.custom(0xFF2196F3));
    final pay = cats.singleWhere((c) => c.name == 'Paie');
    expect(pay.type, CategoryType.income);
    expect(pay.iconId, 'cadeau');
    expect(pay.monthlyBudget, isNull);
  });

  test('every icon of the old app maps to its own icon, never the default '
      'one', () async {
    const mapping = <String, String>{
      'products': 'courses',
      'cafe': 'cafe',
      'transport': 'transport',
      'home': 'maison',
      'present': 'cadeau',
      'heart': 'sante',
      'sport': 'sport',
      'family': 'famille',
      'education': 'education',
      'travels': 'voyage',
      'bank': 'banque',
      'investing': 'investissement',
      'prepaid': 'frais',
      'clothes': 'vetements',
      'green_energy': 'energie',
      'friends': 'amis',
      'chandelier': 'sorties',
      'purse': 'epargne',
      'electronics1': 'electronique',
      'return': 'remboursement',
      'repairs': 'bricolage',
      'other': 'autre',
    };
    final icons = mapping.keys.toList();
    final backup = LegacyBackup(
      accounts: const [
        LegacyAccount(
          uid: 'a1',
          name: 'Compte X',
          colorArgb: 0xFF2196F3,
          balance: 0,
          isSavings: false,
          isActive: true,
          isArchived: false,
          icon: 'wallet',
        ),
      ],
      categories: [
        for (var i = 0; i < icons.length; i++)
          LegacyCategory(
            uid: 'c$i',
            name: 'Cat ${icons[i]}',
            isIncome: false,
            icon: icons[i],
            colorArgb: 0xFF9E9E9E,
            monthlyLimit: null,
            isArchived: false,
          ),
      ],
      entries: [
        for (var i = 0; i < icons.length; i++)
          LegacyEntry(
            id: 'imp-mm-e$i',
            date: DateTime(2026, 11, 2),
            accountUid: 'a1',
            categoryUid: 'c$i',
            amount: -100,
            comment: 'x$i',
          ),
      ],
      transfers: const [],
      scheduled: const [],
      errors: const [],
    );

    await apply(await preview(backup));

    final cats = await categories();
    for (final entry in mapping.entries) {
      final c = cats.singleWhere((c) => c.name == 'Cat ${entry.key}');
      expect(c.iconId, entry.value, reason: entry.key);
    }
  });

  test('an archived category of the old app is created archived, with the '
      'default icon mapping and the operation filed under it', () async {
    await apply(await preview(_archivedCategoryBackup()));

    final cats = await categories();
    final old = cats.singleWhere((c) => c.name == 'Vieille');
    expect(old.archived, isTrue);
    expect(old.iconId, 'maison');
    final t = (await all()).singleWhere((t) => t.id == 'imp-mm-e1');
    expect(t.categoryId, old.id);
  });

  test('an existing account is matched by name and kept as is when it is not '
      'adjusted: its opening balance does not move', () async {
    final before = await balance(DemoData.currentAccountId);
    final p = await preview();
    const choices = LegacyImportChoices(
      accounts: {'Principal': DemoData.currentAccountId},
    );

    await apply(p, choices);

    final current = await account('Compte courant');
    expect(current.openingBalance, const Money(154229));
    expect(
      await balance(DemoData.currentAccountId),
      before + const Money(_principalMoves),
    );
    expect(await accounts(), hasLength(4));
  });

  test('the preview shows the gap of an existing account: the old balance and '
      'the balance here after the import', () async {
    final before = await balance(DemoData.currentAccountId);
    final p = await preview();
    const choices = {'Principal': DemoData.currentAccountId};

    final gap = p.balanceGapFor('Principal', choices)!;

    expect(gap.legacyBalance, _principalBalance);
    expect(gap.balanceAfterImport, before.cents + _principalMoves);
    expect(p.balanceGapFor('Principal', const {}), isNull);
    expect(p.balanceGapFor('Livret Test', choices), isNull);
  });

  test('with the adjust switch, an existing account ends with the balance of '
      'the old app', () async {
    final p = await preview();
    const choices = LegacyImportChoices(
      accounts: {'Principal': DemoData.currentAccountId},
      adjustOpeningBalance: true,
    );

    await apply(p, choices);

    expect(
      await balance(DemoData.currentAccountId),
      const Money(_principalBalance),
    );
    expect(
      (await account('Compte courant')).openingBalance,
      isNot(const Money(154229)),
    );
  });
}
