import 'package:budget/data/db/database.dart';
import 'package:budget/ui/screens/budget/budget_screen.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _accounts = '2 600 €';
const _categories = '2 450 €';

Future<AppDatabase> _openBudget(
  WidgetTester tester, {
  Future<void> Function(AppDatabase db)? prepare,
}) async {
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(() async {
    await setAccountBudget(db, 'acc-current', 200000);
    await setAccountBudget(db, 'acc-joint', 60000);
    await setAccountBudget(db, 'acc-savings', null);
    if (prepare != null) await prepare(db);
  });
  await pumpApp(tester, database: db);
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.budget')));
  await tester.tap(find.byKey(const Key('settings.budget')));
  await tester.pumpAndSettle();
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await _settle(tester);
}

Finder _in(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

Future<int?> _stored(
  WidgetTester tester,
  AppDatabase db,
  String table,
  String id,
) async {
  final rows = (await tester.runAsync(
    () => db
        .customSelect(
          'SELECT monthly_budget FROM $table WHERE id = ?',
          variables: [Variable.withString(id)],
        )
        .get(),
  ))!;
  return rows.single.read<int?>('monthly_budget');
}

void main() {
  testWidgets('header: a 44 round back button, then the title "Budget '
      'mensuel" below it', (tester) async {
    await _openBudget(tester);

    final back = find.byKey(const Key('budget.back'));
    expect(tester.getSize(back), const Size(44, 44));
    final title = find.descendant(
      of: find.byType(BudgetScreen),
      matching: find.textContaining('Budget'),
    );
    expect(
      find.descendant(
        of: find.byType(BudgetScreen),
        matching: find.text('Budget mensuel'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(title.first).dy,
      greaterThanOrEqualTo(tester.getBottomLeft(back).dy),
    );
  });

  testWidgets('summary with DemoData: "Budget des comptes" 2 600 EUR, status '
      '"150 € non répartis", "Catégories 2 450 €", "Non réparti 150 €"', (
    tester,
  ) async {
    await _openBudget(tester);

    expect(_in('budget.summary', 'Budget des comptes'), findsOneWidget);
    expect(_in('budget.summary', _accounts), findsOneWidget);
    expect(_in('budget.status', '150 € non répartis'), findsOneWidget);
    expect(_in('budget.summary', 'Catégories $_categories'), findsOneWidget);
    expect(_in('budget.summary', 'Non réparti 150 €'), findsOneWidget);
  });

  testWidgets('accounts: Compte courant shows "dépensé ce mois 1 732 €" and '
      'its 2 000 € stepper, Livret A "Sans budget" and "–"', (tester) async {
    await _openBudget(tester);

    expect(
      _in('budget.account.acc-current', 'dépensé ce mois 1 732 €'),
      findsOneWidget,
    );
    expect(_in('budget.account.acc-current', '2 000 €'), findsOneWidget);
    expect(_in('budget.account.acc-joint', '600 €'), findsOneWidget);
    expect(_in('budget.account.acc-savings', 'Sans budget'), findsOneWidget);
    expect(_in('budget.account.acc-savings', '–'), findsOneWidget);
    for (final id in ['acc-current', 'acc-joint', 'acc-savings']) {
      expect(find.byKey(Key('budget.account.$id.dec')), findsOneWidget);
      expect(find.byKey(Key('budget.account.$id.inc')), findsOneWidget);
    }
  });

  testWidgets('+ on Compte courant: 2 050 €, "200 € non répartis" and '
      '205 000 cents stored', (tester) async {
    final db = await _openBudget(tester);

    await _tap(tester, 'budget.account.acc-current.inc');

    expect(_in('budget.account.acc-current', '2 050 €'), findsOneWidget);
    expect(_in('budget.status', '200 € non répartis'), findsOneWidget);
    expect(_in('budget.summary', 'Non réparti 200 €'), findsOneWidget);
    expect(await _stored(tester, db, 'accounts', 'acc-current'), 205000);
  });

  testWidgets('- on an account at 50 € goes to 0: "Sans budget" and "–"', (
    tester,
  ) async {
    final db = await _openBudget(
      tester,
      prepare: (db) => setAccountBudget(db, 'acc-joint', 5000),
    );

    await _tap(tester, 'budget.account.acc-joint.dec');

    expect(_in('budget.account.acc-joint', 'Sans budget'), findsOneWidget);
    expect(_in('budget.account.acc-joint', '–'), findsOneWidget);
    expect(
      await _stored(tester, db, 'accounts', 'acc-joint'),
      anyOf(isNull, 0),
    );
    // Floor at 0: a further tap does not go negative.
    await _tap(tester, 'budget.account.acc-joint.dec');
    expect(
      await _stored(tester, db, 'accounts', 'acc-joint'),
      anyOf(isNull, 0),
    );
  });

  testWidgets('categories sorted by decreasing budget with share and spent: '
      'Logement 900 € "37 % du total · dépensé 890 €"', (tester) async {
    await _openBudget(tester);

    expect(
      _in('budget.category.cat-housing', '37 % du total · dépensé 890 €'),
      findsOneWidget,
    );
    expect(_in('budget.category.cat-housing', '900 €'), findsOneWidget);
    double top(String id) =>
        tester.getTopLeft(find.byKey(Key('budget.category.$id'))).dy;
    expect(top('cat-housing'), lessThan(top('cat-groceries')));
    expect(top('cat-groceries'), lessThan(top('cat-restaurants')));
    expect(top('cat-restaurants'), lessThan(top('cat-transport')));
    expect(top('cat-health'), lessThan(top('cat-subscriptions')));
    // Section total on the right of the title.
    expect(find.text(_categories), findsOneWidget);
  });

  testWidgets('category stepper: + adds 10 € (Logement 910 €, 140 € non '
      'répartis), - removes 10 € (Abonnements 60 €)', (tester) async {
    final db = await _openBudget(tester);

    await _tap(tester, 'budget.category.cat-housing.inc');
    expect(_in('budget.category.cat-housing', '910 €'), findsOneWidget);
    expect(await _stored(tester, db, 'categories', 'cat-housing'), 91000);
    expect(_in('budget.status', '140 € non répartis'), findsOneWidget);

    await _tap(tester, 'budget.category.cat-subscriptions.dec');
    expect(_in('budget.category.cat-subscriptions', '60 €'), findsOneWidget);
    expect(await _stored(tester, db, 'categories', 'cat-subscriptions'), 6000);
  });

  testWidgets('categories above the accounts total: red status "Dépassement '
      'de 450 €" with white text', (tester) async {
    await _openBudget(
      tester,
      prepare: (db) => setAccountBudget(db, 'acc-joint', null),
    );

    expect(_in('budget.status', 'Dépassement de 450 €'), findsOneWidget);
    final container = tester.widget<Container>(
      find.byKey(const Key('budget.status')),
    );
    expect(
      (container.decoration! as BoxDecoration).color,
      const Color(0xFFB42318),
    );
    final text = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('budget.status')),
        matching: find.byType(Text),
      ),
    );
    expect(text.style?.color, const Color(0xFFFFFFFF));
  });

  testWidgets('touching an amount opens the keyboard entry: Compte courant '
      '2 100 € is saved', (tester) async {
    final db = await _openBudget(tester);

    final amount = find.descendant(
      of: find.byKey(const Key('budget.account.acc-current')),
      matching: find.text('2 000 €'),
    );
    await tester.ensureVisible(amount);
    await tester.tap(amount);
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(TextField),
    );
    expect(field, findsOneWidget);
    await tester.enterText(field, '2100');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    expect(await _stored(tester, db, 'accounts', 'acc-current'), 210000);
  });

  testWidgets('the closing note explains that categories are shared and an '
      'overrun is flagged, not blocked', (tester) async {
    await _openBudget(tester);

    const note =
        'Les catégories sont communes à tous les comptes : leur total se '
        'compare à la somme des budgets des comptes. Un dépassement est '
        'signalé, pas bloqué.';
    await tester.scrollUntilVisible(
      find.text(note),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('the accounts sit in one card (budget.accounts)', (tester) async {
    await _openBudget(tester);

    expect(find.byKey(const Key('budget.accounts')), findsOneWidget);
    for (final id in ['acc-current', 'acc-joint', 'acc-savings']) {
      expect(
        find.descendant(
          of: find.byKey(const Key('budget.accounts')),
          matching: find.byKey(Key('budget.account.$id')),
        ),
        findsOneWidget,
        reason: id,
      );
    }
  });

  testWidgets('category gauge: Logement 890 spent of 900 is 4 high and '
      'filled at 0.989', (tester) async {
    await _openBudget(tester);

    final gauge = find.byKey(const Key('budget.category.cat-housing.gauge'));
    await tester.ensureVisible(gauge);
    final bar = tester.widget<LinearProgressIndicator>(gauge);
    expect(bar.value, closeTo(0.989, 0.001));
    expect(bar.minHeight, 4);
  });
}
