import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/ui/screens/operations/operations_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_status_finders.dart';
import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester, {AppDatabase? database}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester, database: database);
  await _settle(tester);
}

Future<void> _openOperations(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home.operations.all')));
  await _settle(tester);
  expect(find.byType(OperationsScreen), findsOneWidget);
}

Finder _inRow(String id, Finder f) =>
    find.descendant(of: find.byKey(Key('operations.row.$id')), matching: f);

void main() {
  testWidgets('Opérations: Carrefour City shows the chain with the bank label '
      'and no text pill', (tester) async {
    await _pump(tester);
    await _openOperations(tester);

    expect(
      _inRow('tx-09', semanticsLabel('${linkedPrefix}CB CARREFOUR CITY 25/11')),
      findsOneWidget,
    );
    expect(_inRow('tx-09', find.text('Rapproché')), findsNothing);
    expect(_inRow('tx-09', find.byIcon(Icons.verified_outlined)), findsNothing);
  });

  testWidgets('Opérations: Boulangerie, Le Petit Bistrot and Spotify show the '
      'clock, not the Manuel pill', (tester) async {
    await _pump(tester);
    await _openOperations(tester);

    for (final id in ['tx-10', 'tx-15', 'tx-16']) {
      expect(_inRow(id, semanticsLabel(pendingLabel)), findsOneWidget);
      expect(_inRow(id, find.text('Manuel')), findsNothing);
    }
  });

  testWidgets('Opérations: Monoprix and Courses drive show the red broken '
      'chain', (tester) async {
    await _pump(tester);
    await _openOperations(tester);

    for (final id in ['tx-18', 'tx-20']) {
      expect(_inRow(id, semanticsLabel(absentLabel)), findsOneWidget);
    }
    expect(_inRow('tx-18', find.text('Importé')), findsNothing);
  });

  testWidgets('Opérations: a Livret A operation has no icon and keeps its '
      'Manuel pill', (tester) async {
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'tx-livret',
              accountId: DemoData.savingsAccountId,
              date: DateTime(2026, 11, 20),
              amount: -1000,
              categoryId: const Value('cat-misc'),
              label: 'Retrait livret',
              source: 'manual',
            ),
          ),
    );
    await _pump(tester, database: db);
    await _openOperations(tester);

    expect(find.byKey(const Key('operations.row.tx-livret')), findsOneWidget);
    expect(_inRow('tx-livret', find.text('Manuel')), findsOneWidget);
    // Same kind of operation on the linked Courant account has a status.
    expect(_inRow('tx-10', semanticsLabel(pendingLabel)), findsOneWidget);
    expect(_inRow('tx-livret', semanticsLabel(pendingLabel)), findsNothing);
    expect(_inRow('tx-livret', semanticsLabel(absentLabel)), findsNothing);
    expect(_inRow('tx-livret', semanticsStarting(linkedPrefix)), findsNothing);
  });

  testWidgets(
    'Opérations: an unlinked imported operation has no icon and keeps '
    'its Importé pill',
    (tester) async {
      final db = (await tester.runAsync(demoDatabase))!;
      await tester.runAsync(
        () => db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                id: 'tx-imp',
                accountId: DemoData.currentAccountId,
                date: DateTime(2026, 11, 2),
                amount: -1500,
                categoryId: const Value('cat-groceries'),
                label: 'Ancienne course',
                source: 'imported',
              ),
            ),
      );
      await tester.runAsync(
        () => db
            .into(db.transactions)
            .insert(
              TransactionsCompanion.insert(
                id: 'tx-man',
                accountId: DemoData.currentAccountId,
                date: DateTime(2026, 11, 2),
                amount: -1500,
                categoryId: const Value('cat-groceries'),
                label: 'Course manuelle',
                source: 'manual',
              ),
            ),
      );
      await _pump(tester, database: db);
      await _openOperations(tester);
      expect(_inRow('tx-imp', find.text('Importé')), findsOneWidget);
      // The same entry, manual, is missing at the bank.
      expect(_inRow('tx-man', semanticsLabel(absentLabel)), findsOneWidget);
      expect(_inRow('tx-imp', semanticsLabel(absentLabel)), findsNothing);
      expect(_inRow('tx-imp', semanticsLabel(pendingLabel)), findsNothing);
    },
  );

  testWidgets('Opérations: the legend under the list explains the icons', (
    tester,
  ) async {
    await _pump(tester);
    await _openOperations(tester);

    expect(
      find.textContaining(
        'chaîne = liée à la banque, horloge = en attente de la banque '
        '(5 jours ou moins), chaîne brisée rouge = introuvable à la banque.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Accueil: the latest operations show 3 chains and 3 clocks, no '
      'Manuel pill and no seal', (tester) async {
    await _pump(tester);

    expect(semanticsStarting(linkedPrefix), findsNWidgets(3));
    expect(semanticsLabel(pendingLabel), findsNWidgets(3));
    expect(find.text('Manuel'), findsNothing);
    expect(find.byIcon(Icons.verified_outlined), findsNothing);
  });
}
