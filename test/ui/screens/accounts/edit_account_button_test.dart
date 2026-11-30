import 'package:budget/application/accounts.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/ui/screens/accounts/accounts_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

final _editCourant = find.byKey(const Key('account.edit.acc-current'));

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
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

void main() {
  testWidgets('tapping the pencil of Compte courant opens the sheet '
      '"Modifier le compte" prefilled', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await tester.tap(_editCourant);
    await tester.pumpAndSettle();

    expect(find.text('Modifier le compte'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Compte courant'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Courant'), findsOneWidget);
    expect(find.widgetWithText(TextField, '4821'), findsOneWidget);
    final balance = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Solde actuel'),
    );
    expect(balance.controller!.text, isNotEmpty);
  });

  testWidgets('renaming Compte courant updates the card, the Accueil pills '
      'and the Ajout account sheet', (tester) async {
    final db = await pumpApp(tester);
    await _openAccounts(tester);
    await tester.tap(_editCourant);
    await tester.pumpAndSettle();

    await _type(tester, 'Nom', 'Compte perso');
    await _type(tester, 'Nom court', 'Perso');
    await tester.ensureVisible(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Modifier le compte'), findsNothing);
    expect(find.text('Compte perso'), findsOneWidget);
    expect(find.text('Compte courant'), findsNothing);
    final rows = (await tester.runAsync(() => db.select(db.accounts).get()))!;
    expect(
      rows.singleWhere((a) => a.id == DemoData.currentAccountId).name,
      'Compte perso',
    );

    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    expect(find.text('Perso'), findsWidgets);
    expect(find.text('Courant'), findsNothing);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compte'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Compte perso'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a card outside the pencil selects it without opening '
      'the sheet', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AccountsScreen)),
    );
    expect(container.read(selectedAccountProvider), DemoData.currentAccountId);

    await tester.tap(find.text('Livret A'));
    await tester.pumpAndSettle();

    expect(container.read(selectedAccountProvider), DemoData.savingsAccountId);
    expect(find.text('Modifier le compte'), findsNothing);
  });

  testWidgets('the pencil is a labelled button of at least 48 dp on every '
      'card', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    expect(find.byTooltip('Modifier'), findsNWidgets(3));
    for (final id in ['acc-current', 'acc-joint', 'acc-savings']) {
      final button = find.byKey(Key('account.edit.$id'));
      expect(button, findsOneWidget);
      final size = tester.getSize(button);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });
}
