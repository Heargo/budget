import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _accountsTotal = '2 600 €';
const _categoriesTotal = '2 450 €';

/// Demo data with Courant 1 500 EUR and Joint 1 100 EUR (2 600 EUR), the
/// categories adding up to 2 450 EUR.
Future<AppDatabase> _db(
  WidgetTester tester, {
  List<String> withoutBudget = const [],
}) async {
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(() async {
    await setAccountBudget(db, DemoData.currentAccountId, 150000);
    await setAccountBudget(db, DemoData.jointAccountId, 110000);
    await clearCategoryBudgets(db, withoutBudget);
  });
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openFromSettings(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.budget')));
  await tester.tap(find.byKey(const Key('settings.budget')));
  await tester.pumpAndSettle();
}

Finder _inSummary(String text) => find.descendant(
  of: find.byKey(const Key('budget.summary')),
  matching: find.text(text),
);

Future<void> _editAmount(WidgetTester tester, String key, String amount) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  final field = find.descendant(
    of: find.byType(BottomSheet),
    matching: find.byType(TextField),
  );
  await tester.enterText(field, amount);
  await tester.pump();
  await tester.tap(find.text('Enregistrer'));
  await _settle(tester);
}

Future<int?> _categoryBudget(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async => (await tester.runAsync(
  () => (db.select(db.categories)..where((c) => c.id.equals(id))).getSingle(),
))!.monthlyBudget;

void main() {
  testWidgets('Reglages > Budget: the summary shows 2 600 EUR of accounts, '
      '2 450 EUR of categories and 150 EUR unallocated', (tester) async {
    await pumpApp(tester, database: await _db(tester));
    await _openFromSettings(tester);

    expect(find.byKey(const Key('budget.summary')), findsOneWidget);
    expect(_inSummary(_accountsTotal), findsOneWidget);
    expect(_inSummary('Catégories $_categoriesTotal'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('150 € non répartis'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Comptes black card > Budget opens the same screen', (
    tester,
  ) async {
    await pumpApp(tester, database: await _db(tester));

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('accounts.budget')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('budget.summary')), findsOneWidget);
    expect(find.byKey(const Key('budget.status')), findsOneWidget);
  });

  testWidgets('the screen lists the accounts and the expense categories only', (
    tester,
  ) async {
    await pumpApp(tester, database: await _db(tester));
    await _openFromSettings(tester);

    for (final id in ['acc-current', 'acc-joint', 'acc-savings']) {
      expect(find.byKey(Key('budget.account.$id')), findsOneWidget, reason: id);
    }
    for (final id in ['cat-groceries', 'cat-housing', 'cat-misc']) {
      await tester.ensureVisible(find.byKey(Key('budget.category.$id')));
      expect(
        find.byKey(Key('budget.category.$id')),
        findsOneWidget,
        reason: id,
      );
    }
    expect(find.byKey(const Key('budget.category.cat-salary')), findsNothing);
  });

  testWidgets('two categories without a budget: the line "2 catégories sans '
      'budget" and 450 EUR unallocated', (tester) async {
    final db = await _db(tester, withoutBudget: ['cat-leisure', 'cat-misc']);
    await pumpApp(tester, database: db);
    await _openFromSettings(tester);

    await tester.scrollUntilVisible(
      find.text('2 catégories sans budget'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 catégories sans budget'), findsOneWidget);
    expect(find.text('450 € non répartis'), findsOneWidget);
  });

  testWidgets('Courses 650 -> 800 EUR makes the totals equal: "Réparti"', (
    tester,
  ) async {
    final db = await _db(tester);
    await pumpApp(tester, database: db);
    await _openFromSettings(tester);

    await _editAmount(tester, 'budget.category.cat-groceries', '800');

    expect(await _categoryBudget(tester, db, 'cat-groceries'), 80000);
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('Réparti'),
      ),
      findsOneWidget,
    );
    expect(_inSummary(_accountsTotal), findsOneWidget);
    expect(_inSummary('Catégories $_accountsTotal'), findsOneWidget);
  });

  testWidgets('Courses 650 -> 870 EUR is saved with a warning "Dépassement de '
      '70 €", not blocked', (tester) async {
    final db = await _db(tester);
    await pumpApp(tester, database: db);
    await _openFromSettings(tester);

    await _editAmount(tester, 'budget.category.cat-groceries', '870');

    expect(await _categoryBudget(tester, db, 'cat-groceries'), 87000);
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('Dépassement de 70 €'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('editing Courant to 2 000 EUR saves it and updates the status '
      'to "Dépassement de 450 €"', (tester) async {
    final db = await _db(tester);
    await setBudgetsOnlyCurrent(tester, db);
    await pumpApp(tester, database: db);
    await _openFromSettings(tester);

    await _editAmount(tester, 'budget.account.acc-current', '2000');

    final rows = (await tester.runAsync(
      () => db
          .customSelect(
            "SELECT monthly_budget FROM accounts WHERE id = 'acc-current'",
          )
          .get(),
    ))!;
    expect(rows.single.read<int>('monthly_budget'), 200000);
    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.text('Dépassement de 450 €'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the screen is available in English', (tester) async {
    await pumpApp(
      tester,
      database: await _db(tester),
      locale: const Locale('en'),
    );
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.budget')));
    await tester.tap(find.byKey(const Key('settings.budget')));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.textContaining('150'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('non répartis'), findsNothing);
  });
}

/// Courant alone carries a budget (1 500 EUR), Joint none.
Future<void> setBudgetsOnlyCurrent(WidgetTester tester, AppDatabase db) async {
  await tester.runAsync(
    () => setAccountBudget(db, DemoData.jointAccountId, null),
  );
}
