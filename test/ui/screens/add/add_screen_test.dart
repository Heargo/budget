import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  // Let the in-memory database finish its real async work, then rebuild.
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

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

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

Future<List<TransactionRow>> _transactions(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => db.select(db.transactions).get()))!;

void main() {
  testWidgets('an expense of 23,40 in Courses on Compte courant is written', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = (await _transactions(tester, db)).map((t) => t.id).toSet();
    await _openAddScreen(tester);

    await _tapText(tester, 'Dépense');
    await _typeAmount(tester, '23,40');
    await _tapText(tester, 'Courses');
    await tester.ensureVisible(find.text('Compte'));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Compte');
    await tester.tap(_inSheet('Compte courant'));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final added = (await _transactions(
      tester,
      db,
    )).where((t) => !before.contains(t.id)).toList();
    expect(added, hasLength(1));
    expect(added.single.amount, -2340);
    expect(added.single.source, 'manual');
    expect(added.single.categoryId, 'cat-groceries');
    expect(added.single.accountId, DemoData.currentAccountId);
    expect(added.single.transferId, isNull);
  });

  testWidgets('a transfer of 300 from Courant to Livret A writes two linked '
      'transactions, and the Vers sheet excludes the Depuis account', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = (await _transactions(tester, db)).map((t) => t.id).toSet();
    await _openAddScreen(tester);

    await _tapText(tester, 'Virement');
    expect(find.text('Catégorie de dépense'), findsNothing);
    expect(find.text('Catégorie de revenu'), findsNothing);
    await _typeAmount(tester, '300');

    await _tapText(tester, 'Depuis');
    await tester.tap(_inSheet('Compte courant'));
    await tester.pumpAndSettle();

    await _tapText(tester, 'Vers');
    expect(_inSheet('Compte courant'), findsNothing);
    expect(_inSheet('Livret A'), findsOneWidget);
    await tester.tap(_inSheet('Livret A'));
    await tester.pumpAndSettle();

    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final added = (await _transactions(
      tester,
      db,
    )).where((t) => !before.contains(t.id)).toList();
    expect(added, hasLength(2));
    final out = added.singleWhere((t) => t.amount == -30000);
    final into = added.singleWhere((t) => t.amount == 30000);
    expect(out.accountId, DemoData.currentAccountId);
    expect(into.accountId, DemoData.savingsAccountId);
    expect(out.transferId, isNotNull);
    expect(out.transferId, into.transferId);
  });

  testWidgets('Revenu shows the income categories', (tester) async {
    await pumpApp(tester);
    await _openAddScreen(tester);
    expect(find.text('Catégorie de dépense'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);

    await _tapText(tester, 'Revenu');

    expect(find.text('Catégorie de revenu'), findsOneWidget);
    expect(find.text('Catégorie de dépense'), findsNothing);
    expect(find.text('Salaire'), findsOneWidget);
    expect(find.text('Courses'), findsNothing);
  });

  testWidgets('saving with an empty amount shows a warning toast at the top', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAddScreen(tester);

    await _tapText(tester, 'Enregistrer');

    final toast = find.byKey(const Key('toast'));
    expect(toast, findsOneWidget);
    expect(
      find.descendant(of: toast, matching: find.text('Saisissez un montant')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: toast, matching: find.text('!')),
      findsOneWidget,
    );
    expect(tester.getTopLeft(toast).dy, lessThan(100));
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'saving with an empty amount shows a message and writes nothing',
    (tester) async {
      final db = await pumpApp(tester);
      final before = await _transactions(tester, db);
      await _openAddScreen(tester);

      await _tapText(tester, 'Enregistrer');
      await _settle(tester);

      expect(find.text('Saisissez un montant'), findsOneWidget);
      expect(find.text('Nouvelle opération'), findsOneWidget);
      expect(await _transactions(tester, db), hasLength(before.length));
    },
  );

  testWidgets('opening a new entry focuses the amount field, no keypad', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAddScreen(tester);

    final field = tester.widget<TextField>(find.byKey(const Key('add.amount')));
    expect(field.keyboardType.decimal, isTrue);
    expect(field.focusNode?.hasFocus, isTrue);
    expect(find.text('7'), findsNothing);
    expect(find.byTooltip('Effacer'), findsNothing);
  });

  for (final (input, label) in [('12,5', 'comma'), ('12.50', 'dot')]) {
    testWidgets('typing "$input" ($label) saves an expense of -1250', (
      tester,
    ) async {
      final db = await pumpApp(tester);
      final before = (await _transactions(tester, db)).map((t) => t.id).toSet();
      await _openAddScreen(tester);

      await _typeAmount(tester, input);
      await _tapText(tester, 'Courses');
      await _tapText(tester, 'Enregistrer');
      await _settle(tester);

      final added = (await _transactions(
        tester,
        db,
      )).where((t) => !before.contains(t.id)).toList();
      expect(added, hasLength(1));
      expect(added.single.amount, -1250);
    });
  }

  for (final input in ['abc', '0']) {
    testWidgets('typing "$input" saves nothing and shows the message', (
      tester,
    ) async {
      final db = await pumpApp(tester);
      final before = await _transactions(tester, db);
      await _openAddScreen(tester);

      await _typeAmount(tester, input);
      await _tapText(tester, 'Courses');
      await _tapText(tester, 'Enregistrer');
      await _settle(tester);

      expect(find.text('Saisissez un montant'), findsOneWidget);
      expect(find.text('Nouvelle opération'), findsOneWidget);
      expect(await _transactions(tester, db), hasLength(before.length));
    });
  }
}
