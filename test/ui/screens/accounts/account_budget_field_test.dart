import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

final _editCourant = find.byKey(const Key('account.edit.acc-current'));
Finder get _budgetField => find.widgetWithText(TextField, 'Budget mensuel');

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
  await tester.tap(_editCourant);
  await tester.pumpAndSettle();
}

Future<int?> _stored(WidgetTester tester, AppDatabase db) async {
  final rows = (await tester.runAsync(
    () => db
        .customSelect(
          "SELECT monthly_budget FROM accounts WHERE id = 'acc-current'",
        )
        .get(),
  ))!;
  return rows.single.read<int?>('monthly_budget');
}

Future<void> _save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Enregistrer'));
  await tester.tap(find.text('Enregistrer'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the account sheet has an empty "Budget mensuel" field for an '
      'account without budget', (tester) async {
    await pumpApp(tester);
    await _openSheet(tester);

    await tester.ensureVisible(_budgetField);
    expect(tester.widget<TextField>(_budgetField).controller!.text, isEmpty);
  });

  testWidgets('typing 2000 saves a budget of 200 000 cents', (tester) async {
    final db = await pumpApp(tester);
    await _openSheet(tester);

    await tester.ensureVisible(_budgetField);
    await tester.enterText(_budgetField, '2000');
    await tester.pump();
    await _save(tester);

    expect(await _stored(tester, db), 200000);
  });

  testWidgets('a saved budget is prefilled and emptying the field removes '
      'it', (tester) async {
    final database = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => setAccountBudget(database, DemoData.currentAccountId, 150000),
    );
    final db = await pumpApp(tester, database: database);
    await _openSheet(tester);

    await tester.ensureVisible(_budgetField);
    expect(
      tester.widget<TextField>(_budgetField).controller!.text,
      startsWith('1500'),
    );
    await tester.enterText(_budgetField, '');
    await tester.pump();
    await _save(tester);

    expect(await _stored(tester, db), isNull);
  });
}
