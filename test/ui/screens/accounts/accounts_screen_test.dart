import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/ui/widgets/segmented_toggle.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Amounts as French literals: U+202F thousands separator, U+00A0 before €.
const _total = '11 532,72 €';
const _totalWithLivretJeune = '12 032,72 €';
const _livretJeuneBalance = '500,00 €';
const _livretAAfterEdit = '8 000,00 €';

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextField, label);
  expect(field, findsOneWidget);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pump();
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _addLivretJeune(WidgetTester tester) async {
  await _tap(tester, find.text('Ajouter un compte'));
  await _type(tester, 'Nom', 'Livret jeune');
  await _type(tester, 'Nom court', 'Jeune');
  await _tap(
    tester,
    find.descendant(
      of: find.bySubtype<SegmentedToggle>(),
      matching: find.text('Épargne'),
    ),
  );
  await _type(tester, '4 derniers chiffres', '1234');
  await _tap(tester, find.byTooltip('Couleur 4'));
  await _type(tester, 'Solde actuel', '500');
  await _tap(tester, find.text('Enregistrer'));
  await _settle(tester);
}

void main() {
  testWidgets('the Comptes tab shows Mes comptes, the demo total over 3 '
      'accounts and one card per account', (tester) async {
    await pumpApp(tester);

    await _openAccounts(tester);

    expect(find.text('Mes comptes'), findsOneWidget);
    expect(find.text('Total sur 3 comptes'), findsOneWidget);
    expect(find.text(_total), findsOneWidget);
    expect(find.text('Compte courant'), findsOneWidget);
    expect(find.text('Compte joint'), findsOneWidget);
    expect(find.text('Livret A'), findsOneWidget);
    expect(find.text('•• 4821'), findsOneWidget);
    expect(find.text('•• 1307'), findsOneWidget);
    expect(find.text('•• 0954'), findsOneWidget);
  });

  testWidgets('Virement opens Ajout in transfer mode', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await _tap(tester, find.text('Virement'));

    expect(find.text('Nouvelle opération'), findsOneWidget);
    expect(find.text('Depuis'), findsOneWidget);
    expect(find.text('Vers'), findsOneWidget);
  });

  testWidgets('adding Livret jeune with 500 € lists it, raises the total '
      'to 12 032,72 € over 4 accounts and writes it', (tester) async {
    final db = await pumpApp(tester);
    await _openAccounts(tester);

    await _addLivretJeune(tester);

    expect(find.text('Enregistrer'), findsNothing);
    expect(find.text('Livret jeune'), findsOneWidget);
    expect(find.text('•• 1234'), findsOneWidget);
    expect(find.text(_livretJeuneBalance), findsOneWidget);
    expect(find.text('Total sur 4 comptes'), findsOneWidget);
    expect(find.text(_totalWithLivretJeune), findsOneWidget);
    final rows = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    final added = rows.singleWhere((a) => a.name == 'Livret jeune');
    expect(added.shortName, 'Jeune');
    expect(added.kind, 'savings');
    expect(added.number, '1234');
    expect(added.colorIndex, 3);
    expect(added.openingBalance, 50000);
  });

  testWidgets('the added account is offered in the Compte sheet of Ajout', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    await _addLivretJeune(tester);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Compte'));

    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Livret jeune'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('long-pressing a card opens the form prefilled; setting the '
      'current balance of Livret A to 8 000 € adjusts only the opening '
      'balance', (tester) async {
    final db = await pumpApp(tester);
    final txBefore = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.length;
    await _openAccounts(tester);

    await tester.longPress(find.text('Livret A'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Livret A'), findsOneWidget);
    await _type(tester, 'Solde actuel', '8000');
    await _tap(tester, find.text('Enregistrer'));
    await _settle(tester);

    expect(find.text(_livretAAfterEdit), findsOneWidget);
    final rows = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    final livret = rows.singleWhere((a) => a.id == DemoData.savingsAccountId);
    expect(livret.name, 'Livret A');
    expect(livret.openingBalance, isNot(842000));
    final txAfter = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.length;
    expect(txAfter, txBefore);
  });

  testWidgets('an invalid balance "abc" shows Montant invalide and writes '
      'nothing', (tester) async {
    final db = await pumpApp(tester);
    final before = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    final openingBefore = before
        .singleWhere((a) => a.id == DemoData.savingsAccountId)
        .openingBalance;
    await _openAccounts(tester);
    await tester.longPress(find.text('Livret A'));
    await tester.pumpAndSettle();

    await _type(tester, 'Solde actuel', 'abc');
    await _tap(tester, find.text('Enregistrer'));
    await _settle(tester);

    expect(find.text('Montant invalide'), findsOneWidget);
    expect(find.text('Enregistrer'), findsOneWidget);
    final rows = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    expect(rows, hasLength(3));
    final livret = rows.singleWhere((a) => a.id == DemoData.savingsAccountId);
    expect(livret.openingBalance, openingBefore);
  });

  testWidgets('an invalid balance does not create a new account', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await _openAccounts(tester);
    await _tap(tester, find.text('Ajouter un compte'));
    await _type(tester, 'Nom', 'Livret jeune');
    await _type(tester, 'Nom court', 'Jeune');
    await _type(tester, 'Solde actuel', 'abc');

    await _tap(tester, find.text('Enregistrer'));
    await _settle(tester);

    expect(find.text('Montant invalide'), findsOneWidget);
    final rows = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    expect(rows, hasLength(3));
  });
}
