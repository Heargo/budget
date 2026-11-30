import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/reorder_helpers.dart';

const _names = ['Compte courant', 'Compte joint', 'Livret A'];

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

/// Réorganiser → drag Livret A above Compte courant → Terminé.
Future<void> _moveLivretFirst(WidgetTester tester) async {
  await _openAccounts(tester);
  final reorder = find.byKey(const Key('accounts.reorder'));
  await tester.ensureVisible(reorder);
  await tester.pumpAndSettle();
  await tester.tap(reorder);
  await tester.pumpAndSettle();
  expect(find.byType(ReorderableListView), findsOneWidget);
  await dragHandleOnto(
    tester,
    DemoData.savingsAccountId,
    DemoData.currentAccountId,
  );
  await tester.tap(find.text('Terminé'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Réorganiser opens a reorderable list with a handle per '
      'account, Terminé closes it', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    final reorder = find.byKey(const Key('accounts.reorder'));
    await tester.ensureVisible(reorder);
    await tester.pumpAndSettle();
    expect(find.text('Réorganiser'), findsOneWidget);
    await tester.tap(reorder);
    await tester.pumpAndSettle();

    expect(find.byType(ReorderableListView), findsOneWidget);
    expect(
      find.byKey(reorderHandle(DemoData.currentAccountId)),
      findsOneWidget,
    );
    expect(find.byKey(reorderHandle(DemoData.jointAccountId)), findsOneWidget);
    expect(
      find.byKey(reorderHandle(DemoData.savingsAccountId)),
      findsOneWidget,
    );

    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(find.byType(ReorderableListView), findsNothing);
  });

  testWidgets('by default the cards follow the existing order', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    expect(onScreenOrder(tester, _names), [
      'Compte courant',
      'Compte joint',
      'Livret A',
    ]);
  });

  testWidgets('moving Livret A first: the Comptes cards show it first', (
    tester,
  ) async {
    await pumpApp(tester);

    await _moveLivretFirst(tester);

    expect(onScreenOrder(tester, _names), [
      'Livret A',
      'Compte courant',
      'Compte joint',
    ]);
  });

  testWidgets('moving Livret A first: the Ajout account sheet lists it '
      'first', (tester) async {
    await pumpApp(tester);
    await _moveLivretFirst(tester);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compte courant'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compte courant'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Livret A'),
      ),
      findsOneWidget,
    );
    expect(onScreenOrder(tester, _names), [
      'Livret A',
      'Compte courant',
      'Compte joint',
    ]);
  });

  testWidgets('moving Livret A first: the home pills show it right after '
      'Tous les comptes', (tester) async {
    await pumpApp(tester);
    await _moveLivretFirst(tester);

    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();

    expect(
      onScreenOrderHorizontal(tester, [
        'Tous les comptes',
        'Courant',
        'Joint',
        'Livret',
      ]),
      ['Tous les comptes', 'Livret', 'Courant', 'Joint'],
    );
  });

  testWidgets('in English the buttons read Reorder and Done', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Accounts'));
    await tester.pumpAndSettle();

    final reorder = find.byKey(const Key('accounts.reorder'));
    await tester.ensureVisible(reorder);
    await tester.pumpAndSettle();
    expect(find.text('Reorder'), findsOneWidget);
    await tester.tap(reorder);
    await tester.pumpAndSettle();

    expect(find.text('Done'), findsOneWidget);
  });
}
