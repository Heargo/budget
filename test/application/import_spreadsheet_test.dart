import 'dart:io';

import 'package:budget/application/categories.dart';
import 'package:budget/application/import.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/import/spreadsheet_parser.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_fixtures.dart';
import '../helpers/pump_app.dart';
import '../helpers/sync_setup.dart';

// sample.xlsx on the demo data, by hand:
// - 16 valid rows: 12 expenses, 2 incomes, 2 transfers (a transfer is one row);
//   1 rejected row (USD).
// - 1 row is already entered: "Carrefour City" 23,40 on 2026-11-26 on the
//   current account, like the demo's tx-09.
// - 15 rows are imported by default, 16 when the switch is off.
// - the demo has 23 transactions; the 15 rows add 13 single operations and
//   2 transfers of 2 legs: 23 + 17 = 40.
// - November expenses: demo 204 257 cents + imported 84 886 = 289 143.
/// One expense on "Principal": same day and amount as the demo's tx-08
/// (Pharmacie, 42,00 on the current account, entered by hand).
SpreadsheetImport _principalPharmacy() => SpreadsheetImport(
  expenses: [
    ImportedEntry(
      id: 'imp-0000000000000002',
      sheet: 'Dépenses',
      date: DateTime(2026, 11, 20),
      account: 'Principal',
      category: 'Santé',
      amount: -4200,
      comment: 'Pharmacie',
    ),
  ],
  incomes: const [],
  transfers: const [],
  accounts: const {'Principal': 1},
  categories: const {'Santé': 1},
  from: DateTime(2026, 11, 20),
  to: DateTime(2026, 11, 20),
  errors: const [],
);

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late SpreadsheetImport file;

  setUp(() async {
    db = await demoDatabase();
    file = parseSpreadsheet(
      File('test/fixtures/import/sample.xlsx').readAsBytesSync(),
    );
  });

  ProviderContainer containerWith({FakeBankSource? source}) {
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
        if (source != null) bankSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  tearDown(() => db.close());

  Future<ImportPreview> preview() =>
      previewImport(container.read(useCaseRefProvider), file);

  Future<ImportResult> apply(
    ImportPreview p, [
    ImportChoices choices = const ImportChoices(),
  ]) => applyImport(container.read(useCaseRefProvider), p, choices);

  Future<List<Transaction>> all() =>
      container.read(transactionRepositoryProvider).watchAll().first;

  Future<List<Transaction>> labelled(String label) async => [
    for (final t in await all())
      if (t.label == label) t,
  ];

  Future<List<Account>> accounts() =>
      container.read(accountRepositoryProvider).watchAll().first;

  Future<List<Category>> categories() =>
      container.read(categoryRepositoryProvider).watchAll().first;

  test('previewImport proposes the existing category for "Courses", a new '
      'one for an unknown name and a new account for "Principal"', () async {
    containerWith();
    final p = await preview();

    expect(p.categoryMatches['Courses'], 'cat-groceries');
    expect(p.categoryMatches['Salaire'], 'cat-salary');
    expect(p.categoryMatches.containsKey('Voyage'), isTrue);
    expect(p.categoryMatches['Voyage'], isNull);
    expect(p.accountMatches['Compte courant'], DemoData.currentAccountId);
    expect(p.accountMatches.containsKey('Principal'), isTrue);
    expect(p.accountMatches['Principal'], isNull);
  });

  test('previewImport matches names without case or accents', () async {
    containerWith();
    file = SpreadsheetImport(
      expenses: [
        ImportedEntry(
          id: 'imp-0000000000000001',
          sheet: 'Dépenses',
          date: DateTime(2026, 11, 1),
          account: 'COMPTE COURANT',
          category: 'sante',
          amount: -100,
          comment: 'x',
        ),
      ],
      incomes: const [],
      transfers: const [],
      accounts: const {'COMPTE COURANT': 1},
      categories: const {'sante': 1},
      from: DateTime(2026, 11, 1),
      to: DateTime(2026, 11, 1),
      errors: const [],
    );
    final p = await preview();

    expect(p.categoryMatches['sante'], 'cat-health');
    expect(p.accountMatches['COMPTE COURANT'], DemoData.currentAccountId);
  });

  test('previewImport counts the already entered row and none imported '
      'yet', () async {
    containerWith();
    final p = await preview();

    expect(p.alreadyEntered, 1);
    expect(p.alreadyImported, 0);
  });

  test('applyImport creates the new accounts (opening balance 0) and the '
      'new categories', () async {
    containerWith();
    final result = await apply(await preview());

    expect(result.imported, 15);
    final accs = await accounts();
    expect(accs, hasLength(5));
    final principal = accs.singleWhere((a) => a.name == 'Principal');
    expect(principal.openingBalance, const Money(0));
    expect(accs.where((a) => a.name == 'Livret'), hasLength(1));
    final cats = await categories();
    expect(cats.where((c) => c.name == 'Voyage'), hasLength(1));
    expect(cats.where((c) => c.name == 'Lecture'), hasLength(1));
    expect(cats.where((c) => c.name == 'Courses'), hasLength(1));
    expect(await all(), hasLength(40));
  });

  test('applyImport writes imported operations on the matched account and '
      'category', () async {
    containerWith();
    await apply(await preview());

    final carrefour = (await labelled('Carrefour')).single;
    expect(carrefour.source, TransactionSource.imported);
    expect(carrefour.accountId, DemoData.currentAccountId);
    expect(carrefour.categoryId, 'cat-groceries');
    expect(carrefour.amount, const Money(-648));
    expect(carrefour.date, DateTime(2026, 11, 26));
    final primeur = (await labelled('Primeur')).single;
    final principal = (await accounts()).singleWhere(
      (a) => a.name == 'Principal',
    );
    expect(primeur.accountId, principal.id);
    expect(primeur.amount, const Money(-1200));
    expect(await labelled('Marché'), hasLength(2));
  });

  test('changing "Principal" to "Compte courant" puts its operations on '
      'the current account and creates no "Principal"', () async {
    containerWith();
    final p = await preview();
    await apply(
      p,
      const ImportChoices(accounts: {'Principal': DemoData.currentAccountId}),
    );

    expect(
      (await labelled('Primeur')).single.accountId,
      DemoData.currentAccountId,
    );
    expect(
      (await labelled('Péage')).single.accountId,
      DemoData.currentAccountId,
    );
    final accs = await accounts();
    expect(accs.where((a) => a.name == 'Principal'), isEmpty);
    expect(accs, hasLength(4));
  });

  test('a changed category match files the operations there', () async {
    containerWith();
    final p = await preview();
    await apply(p, const ImportChoices(categories: {'Courses': 'cat-misc'}));

    expect((await labelled('Carrefour')).single.categoryId, 'cat-misc');
  });

  test('a transfer gives two opposite operations sharing a transferId, '
      'left out of the month expenses', () async {
    containerWith();
    await apply(await preview());

    final legs = await labelled('Épargne');
    expect(legs, hasLength(2));
    final out = legs.singleWhere((t) => t.amount.cents < 0);
    final inn = legs.singleWhere((t) => t.amount.cents > 0);
    expect(out.amount, const Money(-15000));
    expect(inn.amount, const Money(15000));
    expect(out.transferId, isNotNull);
    expect(inn.transferId, out.transferId);
    expect(out.accountId, DemoData.currentAccountId);
    final livret = (await accounts()).singleWhere((a) => a.name == 'Livret');
    expect(inn.accountId, livret.id);
    expect(out.source, TransactionSource.imported);
    expect(inn.source, TransactionSource.imported);
    expect(out.categoryId, isNull);

    final total = await container
        .read(transactionRepositoryProvider)
        .watchExpenseTotal(from: DateTime(2026, 11), to: DateTime(2026, 12))
        .first;
    expect(total, const Money(289143));
  });

  test('importing the same file twice: the second preview has nothing '
      'left to import', () async {
    containerWith();
    final first = await apply(await preview());
    expect(first.imported, 15);

    final again = await preview();
    expect(again.alreadyImported, 15);
    expect(again.alreadyEntered, 1);
    final second = await apply(again);
    expect(second.imported, 0);
    expect(await all(), hasLength(40));
    expect((await accounts()), hasLength(5));
  });

  test(
    'a row already entered by hand is skipped when the switch is on',
    () async {
      containerWith();
      final result = await apply(await preview());

      expect(result.imported, 15);
      final carrefourCity = await labelled('Carrefour City');
      expect(carrefourCity, hasLength(1));
      expect(carrefourCity.single.id, 'tx-09');
    },
  );

  test('a row already entered by hand is imported when the switch is '
      'off', () async {
    containerWith();
    final result = await apply(
      await preview(),
      const ImportChoices(skipAlreadyEntered: false),
    );

    expect(result.imported, 16);
    final carrefourCity = await labelled('Carrefour City');
    expect(carrefourCity, hasLength(2));
    expect(
      carrefourCity.where((t) => t.source == TransactionSource.imported),
      hasLength(1),
    );
    expect(await all(), hasLength(41));
  });

  test('"already entered" follows the chosen account: a "Principal" row '
      'matching a manual current-account operation is skipped', () async {
    containerWith();
    file = _principalPharmacy();
    final p = await preview();
    const onCurrent = {'Principal': DemoData.currentAccountId};

    final skipped = await apply(p, const ImportChoices(accounts: onCurrent));

    expect(skipped.imported, 0);
    expect(await labelled('Pharmacie'), hasLength(1));
  });

  test('a "Principal" row matching a current-account operation is imported '
      'when the switch is off', () async {
    containerWith();
    file = _principalPharmacy();
    final p = await preview();

    final result = await apply(
      p,
      const ImportChoices(
        accounts: {'Principal': DemoData.currentAccountId},
        skipAlreadyEntered: false,
      ),
    );

    expect(result.imported, 1);
    expect(await labelled('Pharmacie'), hasLength(2));
  });

  test('a row is not "already entered" once its account is changed to a new '
      'one: Carrefour City is imported even with the switch on', () async {
    containerWith();
    final p = await preview();

    final result = await apply(
      p,
      const ImportChoices(accounts: {'Compte courant': null}),
    );

    expect(result.imported, 16);
    final carrefourCity = await labelled('Carrefour City');
    expect(carrefourCity, hasLength(2));
    final imported = carrefourCity.singleWhere(
      (t) => t.source == TransactionSource.imported,
    );
    expect(imported.accountId, isNot(DemoData.currentAccountId));
  });

  test('after an import, a sync creates no "Saisie non trouvée" for the '
      'imported operations', () async {
    containerWith(
      source: FakeBankSource(transactions: loadBankFixture('five_cases')),
    );
    await dropMockupHistoryEntries(db);
    await apply(await preview());

    await container.read(runSyncProvider)();

    final sub = container.listen(openItemsProvider, (_, _) {});
    addTearDown(sub.close);
    final items = await container.read(openItemsProvider.future);
    expect(items.whereType<MissingEntryItem>(), isEmpty);
    final imported = (await all()).where(
      (t) => t.source == TransactionSource.imported,
    );
    expect(imported, hasLength(17));
  });
}
