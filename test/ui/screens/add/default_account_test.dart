import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/default_account_fixtures.dart';
import '../../../helpers/pump_app.dart';

Future<void> _openAddScreen(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _typeAmount(WidgetTester tester, String keys) async {
  await tester.enterText(find.byKey(const Key('add.amount')), keys);
  await tester.pumpAndSettle();
}

Future<List<TransactionRow>> _added(
  WidgetTester tester,
  AppDatabase db,
  Set<String> before,
) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  final all = (await tester.runAsync(() => db.select(db.transactions).get()))!;
  return all.where((t) => !before.contains(t.id)).toList();
}

Future<Set<String>> _ids(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.select(db.transactions).get()))!
        .map((t) => t.id)
        .toSet();

void main() {
  testWidgets('with Joint as default account an expense is written on '
      'Compte joint', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);
    final before = await _ids(tester, db);
    await _openAddScreen(tester);

    expect(find.text('Compte joint'), findsOneWidget);
    await _tapText(tester, 'Dépense');
    await _typeAmount(tester, '23,40');
    await _tapText(tester, 'Courses');
    await _tapText(tester, 'Enregistrer');

    final added = await _added(tester, db, before);
    expect(added, hasLength(1));
    expect(added.single.amount, -2340);
    expect(added.single.accountId, DemoData.jointAccountId);
  });

  testWidgets('an income is also preselected on Compte joint', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);
    final before = await _ids(tester, db);
    await _openAddScreen(tester);

    await _tapText(tester, 'Revenu');
    await _typeAmount(tester, '100');
    await _tapText(tester, 'Autre revenu');
    await _tapText(tester, 'Enregistrer');

    final added = await _added(tester, db, before);
    expect(added, hasLength(1));
    expect(added.single.amount, 10000);
    expect(added.single.accountId, DemoData.jointAccountId);
  });

  testWidgets('a transfer leaves from Compte joint ("Depuis")', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);
    final before = await _ids(tester, db);
    await _openAddScreen(tester);

    await _tapText(tester, 'Virement');
    await _typeAmount(tester, '300');
    await _tapText(tester, 'Vers');
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Livret A'),
      ),
    );
    await tester.pumpAndSettle();
    await _tapText(tester, 'Enregistrer');

    final added = await _added(tester, db, before);
    expect(added, hasLength(2));
    expect(
      added.singleWhere((t) => t.amount == -30000).accountId,
      DemoData.jointAccountId,
    );
    expect(
      added.singleWhere((t) => t.amount == 30000).accountId,
      DemoData.savingsAccountId,
    );
  });

  testWidgets('a default account that does not exist falls back to the first '
      'active account without error', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await tester.runAsync(
      () => (db.delete(
        db.settings,
      )..where((s) => s.key.equals('defaultAccountId'))).go(),
    );
    await tester.runAsync(
      () => db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'defaultAccountId',
              value: 'acc-ghost',
            ),
          ),
    );
    await pumpApp(tester, database: db);
    await _openAddScreen(tester);

    expect(tester.takeException(), isNull);
    expect(find.text('Compte courant'), findsOneWidget);
  });

  testWidgets('"+ Ajouter un paiement programmé" from Livret A keeps Livret '
      'A, whatever the default account', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Livret A'));
    await tester.pumpAndSettle();

    final add = find.text('+ Ajouter un paiement programmé');
    await tester.scrollUntilVisible(
      add,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsOneWidget);
    expect(find.text('Livret A'), findsOneWidget);
    expect(find.text('Compte joint'), findsNothing);
  });
}
