import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/screens/add/add_screen.dart';
import 'package:budget/ui/screens/operations/operations_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+2212 minus, U+202F groups thousands, U+00A0 before €.
const spentAll = '2 042,57 €';
const spentJoint = '310,30 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<AppDatabase> _pumpOperations(
  WidgetTester tester, {
  String? homeAccount,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester);
  await _settle(tester);
  if (homeAccount != null) {
    await tester.tap(find.text(homeAccount).first);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('home.operations.all')));
  await _settle(tester);
  return db;
}

Finder _row(String id) => find.byKey(Key('operations.row.$id'));

Finder _inRows(String text) => find.descendant(
  of: find.byType(OperationsScreen),
  matching: find.text(text),
);

Future<TransactionRow> _dbRow(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async => (await tester.runAsync(
  () => (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle(),
))!;

Future<int> _count(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.select(db.transactions).get()))!.length;

Future<void> _swipe(WidgetTester tester, String id) async {
  await tester.drag(_row(id), const Offset(-600, 0));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('"Tout voir" opens Opérations on November, all accounts: 21 '
      'rows, Boulangerie under Aujourd\'hui at the top', (tester) async {
    await _pumpOperations(tester);

    expect(find.byType(OperationsScreen), findsOneWidget);
    for (var i = 1; i <= 14; i++) {
      final id = 'tx-${i.toString().padLeft(2, '0')}';
      expect(_row(id), findsOneWidget, reason: id);
    }
    expect(_inRows("Aujourd'hui"), findsOneWidget);
    expect(_inRows('Hier'), findsOneWidget);
    expect(
      tester.getTopLeft(_row('tx-10')).dy,
      lessThan(tester.getTopLeft(_row('tx-09')).dy),
    );
    expect(
      tester.getTopLeft(_inRows("Aujourd'hui")).dy,
      lessThan(tester.getTopLeft(_row('tx-10')).dy),
    );
    expect(
      tester.getTopLeft(_row('tx-09')).dy,
      lessThan(tester.getTopLeft(_row('tx-01')).dy),
    );
  });

  testWidgets('a row shows label, category · account, source badge and the '
      'signed amount', (tester) async {
    await _pumpOperations(tester);

    final row = _row('tx-09');
    expect(
      find.descendant(of: row, matching: find.text('Carrefour City')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('Courses · Courant')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label ==
                  'Validée par la banque · liée à une transaction',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: row, matching: find.text('−23,40 €')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('tx-10'), matching: find.text('Manuel')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('tx-03'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label ==
                  'Validée par la banque · créée depuis le relevé',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _row('tx-03'), matching: find.text('Banque')),
      findsNothing,
    );
  });

  testWidgets('the filtered total shows the sum of the expenses', (
    tester,
  ) async {
    await _pumpOperations(tester);

    expect(_inRows(spentAll), findsOneWidget);
  });

  testWidgets('it opens on the Home account filter: Joint gives 5 rows and '
      'its total', (tester) async {
    await _pumpOperations(tester, homeAccount: 'Joint');

    for (final id in ['tx-11', 'tx-12', 'tx-13', 'tx-14', 'tx-20']) {
      expect(_row(id), findsOneWidget);
    }
    expect(_row('tx-10'), findsNothing);
    expect(_inRows(spentJoint), findsOneWidget);
  });

  testWidgets('account pills filter the list', (tester) async {
    await _pumpOperations(tester);

    await tester.tap(find.byKey(const Key('operations.account.acc-joint')));
    await tester.pumpAndSettle();

    expect(_row('tx-11'), findsOneWidget);
    expect(_row('tx-10'), findsNothing);

    await tester.tap(find.byKey(const Key('operations.account.acc-current')));
    await tester.pumpAndSettle();

    expect(_row('tx-10'), findsOneWidget);
    expect(_row('tx-11'), findsNothing);
  });

  testWidgets(
    'type Revenus shows only Salaire and the refund; Tout brings the rest back',
    (tester) async {
      await _pumpOperations(tester);

      await tester.tap(find.byKey(const Key('operations.type.income')));
      await tester.pumpAndSettle();

      expect(_row('tx-01'), findsOneWidget);
      expect(_row('tx-17'), findsOneWidget);
      expect(_row('tx-02'), findsNothing);
      expect(_row('tx-10'), findsNothing);

      await tester.tap(find.byKey(const Key('operations.type.all')));
      await tester.pumpAndSettle();

      expect(_row('tx-10'), findsOneWidget);
    },
  );

  testWidgets('type Virements keeps only the demo transfer to the Livret A', (
    tester,
  ) async {
    await _pumpOperations(tester);

    await tester.tap(find.byKey(const Key('operations.type.transfer')));
    await tester.pumpAndSettle();

    expect(_row('tx-21'), findsOneWidget);
    expect(_row('tx-10'), findsNothing);
  });

  testWidgets('type Virements on an account without transfer: "Aucune '
      'opération"', (tester) async {
    await _pumpOperations(tester, homeAccount: 'Joint');

    await tester.tap(find.byKey(const Key('operations.type.transfer')));
    await tester.pumpAndSettle();

    expect(find.text('Aucune opération'), findsOneWidget);
    expect(_row('tx-21'), findsNothing);
  });

  testWidgets('the Courant pill keeps the Pharmacie row and drops the joint '
      'Pharmacie du Marché', (tester) async {
    await _pumpOperations(tester);

    await tester.tap(find.byKey(const Key('operations.account.acc-current')));
    await tester.pumpAndSettle();

    expect(_row('tx-08'), findsOneWidget);
    expect(_row('tx-14'), findsNothing);
  });

  testWidgets('search "pharma" keeps the two Pharmacie rows', (tester) async {
    await _pumpOperations(tester);

    await tester.enterText(
      find.byKey(const Key('operations.search')),
      'pharma',
    );
    await tester.pumpAndSettle();

    expect(_row('tx-08'), findsOneWidget);
    expect(_row('tx-14'), findsOneWidget);
    expect(_row('tx-10'), findsNothing);
  });

  testWidgets('search "courses" also finds the Courses category rows', (
    tester,
  ) async {
    await _pumpOperations(tester);

    await tester.enterText(
      find.byKey(const Key('operations.search')),
      'courses',
    );
    await tester.pumpAndSettle();

    for (final id in ['tx-03', 'tx-09', 'tx-10', 'tx-11']) {
      expect(_row(id), findsOneWidget, reason: id);
    }
    expect(_row('tx-08'), findsNothing);
  });

  testWidgets('search without result shows "Aucune opération"', (tester) async {
    await _pumpOperations(tester);

    await tester.enterText(find.byKey(const Key('operations.search')), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Aucune opération'), findsOneWidget);
  });

  testWidgets('a transfer appears once as "Courant → Joint"; swiping deletes '
      'both movements', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await tester.runAsync(
      () => addTransfer(
        repository: container.read(transactionRepositoryProvider),
        clock: container.read(clockProvider),
        fromAccountId: DemoData.currentAccountId,
        toAccountId: DemoData.jointAccountId,
        amount: const Money(30000),
        label: 'Virement test',
      ),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await _settle(tester);

    expect(find.text('Courant → Joint'), findsOneWidget);
    final rows = find.byWidgetPredicate(
      (w) => w.key.toString().startsWith("[<'operations.row."),
    );
    expect(rows, findsNWidgets(22));

    await tester.drag(find.text('Courant → Joint'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer').last);
    await _settle(tester);

    expect(find.text('Courant → Joint'), findsNothing);
    expect(await _count(tester, db), 23);
  });

  testWidgets('touching Boulangerie opens the edit screen; 4,20 → 5,00 '
      'updates the base, the list and the total', (tester) async {
    final db = await _pumpOperations(tester);

    await tester.tap(_row('tx-10'));
    await tester.pumpAndSettle();
    expect(find.byType(AddScreen), findsOneWidget);
    expect(find.text("Modifier l'opération"), findsOneWidget);

    await tester.enterText(find.byKey(const Key('add.amount')), '5,00');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    expect((await _dbRow(tester, db, 'tx-10')).amount, -500);
    expect(find.byType(AddScreen), findsNothing);
    expect(_inRows('−5,00 €'), findsOneWidget);
    expect(_inRows('2 043,37 €'), findsOneWidget);
    expect(_inRows(spentAll), findsNothing);
  });

  testWidgets('swiping Boulangerie then confirming deletes it, without the '
      'bank warning', (tester) async {
    final db = await _pumpOperations(tester);

    await _swipe(tester, 'tx-10');

    expect(find.text('Supprimer cette opération ?'), findsOneWidget);
    expect(find.textContaining('relevé bancaire'), findsNothing);
    await tester.tap(find.text('Supprimer').last);
    await _settle(tester);

    expect(_row('tx-10'), findsNothing);
    expect(await _count(tester, db), 22);
  });

  testWidgets('cancelling the swipe confirmation keeps the operation', (
    tester,
  ) async {
    final db = await _pumpOperations(tester);

    await _swipe(tester, 'tx-10');
    await tester.tap(find.text('Annuler'));
    await _settle(tester);

    expect(_row('tx-10'), findsOneWidget);
    expect(await _count(tester, db), 23);
  });

  testWidgets('swiping Auchan (bank) shows the bank warning before '
      'deleting', (tester) async {
    final db = await _pumpOperations(tester);

    await _swipe(tester, 'tx-03');

    expect(find.textContaining('relevé bancaire'), findsOneWidget);
    expect(await _count(tester, db), 23);
    await tester.tap(find.text('Supprimer').last);
    await _settle(tester);

    expect(_row('tx-03'), findsNothing);
    expect(await _count(tester, db), 22);
  });

  testWidgets('Carrefour City (matched): banner, locked amount; "Modifier '
      'quand même" + confirmation unlocks it and the save keeps the source', (
    tester,
  ) async {
    final db = await _pumpOperations(tester);

    await tester.tap(_row('tx-09'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit.bankBanner')), findsOneWidget);
    expect(find.text('Validée par la banque'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byKey(const Key('add.amount'))).readOnly,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('edit.unlock')));
    await tester.pumpAndSettle();
    expect(find.textContaining('relevé'), findsWidgets);
    await tester.tap(find.text('Modifier quand même').last);
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byKey(const Key('add.amount'))).readOnly,
      isFalse,
    );
    await tester.enterText(find.byKey(const Key('add.amount')), '30,00');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    final row = await _dbRow(tester, db, 'tx-09');
    expect(row.amount, -3000);
    expect(row.source, 'matched');
  });

  testWidgets('a manual operation has no bank banner', (tester) async {
    await _pumpOperations(tester);

    await tester.tap(_row('tx-10'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit.bankBanner')), findsNothing);
    expect(find.byKey(const Key('edit.unlock')), findsNothing);
  });

  testWidgets('deleting a bank operation from the Add screen shows the bank '
      'warning', (tester) async {
    final db = await _pumpOperations(tester);

    await tester.tap(_row('tx-03'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('relevé bancaire'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Supprimer').last);
    await _settle(tester);

    expect(await _count(tester, db), 22);
  });
}
