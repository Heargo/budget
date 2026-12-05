import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/app.dart';
import 'package:budget/ui/screens/add/add_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+2212 minus, U+202F groups thousands, U+00A0 before €.
const spentAll = '2 042,57 €';
const spentAllAfterEdit = '2 043,37 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<AppDatabase> _pumpHome(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester, locale: locale);
  await _settle(tester);
  return db;
}

Finder _inAdd(String text) =>
    find.descendant(of: find.byType(AddScreen), matching: find.text(text));

Future<void> _openEdit(
  WidgetTester tester,
  String label, {
  String title = "Modifier l'opération",
}) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
  expect(_inAdd(title), findsOneWidget);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<TransactionRow> _row(
  WidgetTester tester,
  AppDatabase db,
  String label,
) async => (await tester.runAsync(
  () => (db.select(
    db.transactions,
  )..where((t) => t.label.equals(label))).getSingle(),
))!;

void main() {
  testWidgets('touching Boulangerie opens the edit screen, prefilled', (
    tester,
  ) async {
    await _pumpHome(tester);

    await _openEdit(tester, 'Boulangerie');

    expect(find.text("Modifier l'opération"), findsOneWidget);
    expect(find.text('Nouvelle opération'), findsNothing);
    expect(_inAdd('−4,20 €'), findsOneWidget);
    expect(_inAdd('Compte courant'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
    expect(_inAdd('Montant fixé par la banque'), findsNothing);
  });

  testWidgets('the prefilled amount follows the language: −€4.20 in English', (
    tester,
  ) async {
    await _pumpHome(tester, locale: const Locale('en'));

    await _openEdit(tester, 'Boulangerie', title: 'Edit transaction');

    expect(_inAdd('−€4.20'), findsOneWidget);
  });

  testWidgets('Boulangerie 4,20 → 5,00: the base and the Home total are '
      'updated', (tester) async {
    final db = await _pumpHome(tester);
    expect(find.text(spentAll), findsOneWidget);

    await _openEdit(tester, 'Boulangerie');
    await tester.enterText(find.byKey(const Key('add.amount')), '5,00');
    await tester.pump();
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final row = await _row(tester, db, 'Boulangerie');
    expect(row.amount, -500);
    expect(row.categoryId, 'cat-groceries');
    expect(row.accountId, DemoData.currentAccountId);
    expect(find.text("Modifier l'opération"), findsNothing);
    expect(find.text(spentAllAfterEdit), findsOneWidget);
    expect(find.text(spentAll), findsNothing);
  });

  testWidgets('a matched entry has a read-only amount field and says why; '
      'its category stays editable', (tester) async {
    final db = await _pumpHome(tester);

    await _openEdit(tester, 'Carrefour City');

    expect(find.text("Modifier l'opération"), findsOneWidget);
    // The field and the card of the bank transaction linked to it.
    expect(_inAdd('−23,40 €'), findsNWidgets(2));
    expect(_inAdd('Montant fixé par la banque'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const Key('add.amount')));
    expect(field.readOnly, isTrue);
    expect(field.focusNode?.hasFocus ?? false, isFalse);
    expect(find.text('7'), findsNothing);
    expect(find.byTooltip('Effacer'), findsNothing);
    expect(field.controller?.text, contains('23,40'));

    await _tapText(tester, 'Restaurants');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final row = await _row(tester, db, 'Carrefour City');
    expect(row.amount, -2340);
    expect(row.categoryId, 'cat-restaurants');
  });

  testWidgets('Supprimer asks for confirmation; Annuler keeps the entry', (
    tester,
  ) async {
    final db = await _pumpHome(tester);
    await _openEdit(tester, 'Boulangerie');

    await _tapText(tester, 'Supprimer');
    expect(find.text('Supprimer cette opération ?'), findsOneWidget);
    await _tapText(tester, 'Annuler');

    expect(find.text('Supprimer cette opération ?'), findsNothing);
    expect(find.text("Modifier l'opération"), findsOneWidget);
    expect((await _row(tester, db, 'Boulangerie')).amount, -420);
  });

  testWidgets('Supprimer then confirming deletes the entry and updates the '
      'total', (tester) async {
    final db = await _pumpHome(tester);
    await _openEdit(tester, 'Boulangerie');

    await _tapText(tester, 'Supprimer');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Supprimer'),
      ),
    );
    await tester.pumpAndSettle();
    await _settle(tester);

    final rows = (await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.label.equals('Boulangerie'))).get(),
    ))!;
    expect(rows, isEmpty);
    expect(find.text("Modifier l'opération"), findsNothing);
    expect(find.text('Boulangerie'), findsNothing);
    // 2 042,57 − 4,20.
    expect(find.text('2 038,37 €'), findsOneWidget);
  });

  testWidgets('deleting a transfer from the edit screen removes both '
      'movements', (tester) async {
    final db = await _pumpHome(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BudgetApp)),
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

    await _openEdit(tester, 'Virement test');
    expect(find.text("Modifier l'opération"), findsOneWidget);
    await _tapText(tester, 'Supprimer');
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Supprimer'),
      ),
    );
    await tester.pumpAndSettle();
    await _settle(tester);

    final rows = (await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.label.equals('Virement test'))).get(),
    ))!;
    expect(rows, isEmpty);
  });

  testWidgets('Enregistrer is disabled as soon as it is pressed', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openEdit(tester, 'Boulangerie');
    ButtonStyleButton save() =>
        tester.widget<ButtonStyleButton>(find.byKey(const Key('add.save')));
    expect(save().onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pump();

    expect(save().onPressed, isNull);
    await _settle(tester);
  });
}
