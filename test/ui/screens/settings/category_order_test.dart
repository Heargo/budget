import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/reorder_helpers.dart';

const _expenses = [
  'Courses',
  'Logement',
  'Transport',
  'Restaurants',
  'Loisirs',
  'Abonnements',
  'Santé',
  'Divers',
];
const _incomes = ['Salaire', 'Remboursement', 'Autre revenu'];

/// A tall surface so every row is on screen without scrolling.
void _tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

/// Réorganiser (dépenses) → drag Restaurants above Courses → Terminé.
Future<void> _moveRestaurantsFirst(WidgetTester tester) async {
  await _openSettings(tester);
  final reorder = find.byKey(const Key('settings.reorder.expense'));
  await tester.ensureVisible(reorder);
  await tester.pumpAndSettle();
  await tester.tap(reorder);
  await tester.pumpAndSettle();
  expect(find.byType(ReorderableListView), findsOneWidget);
  await dragHandleOnto(tester, 'cat-restaurants', 'cat-groceries');
  await tester.tap(find.text('Terminé'));
  await tester.pumpAndSettle();
}

const _restaurantsFirst = [
  'Restaurants',
  'Courses',
  'Logement',
  'Transport',
  'Loisirs',
  'Abonnements',
  'Santé',
  'Divers',
];

void main() {
  testWidgets('Réglages › Catégories: Réorganiser per type opens a '
      'reorderable list of that type only', (tester) async {
    _tallSurface(tester);
    await pumpApp(tester);
    await _openSettings(tester);

    expect(find.byKey(const Key('settings.reorder.expense')), findsOneWidget);
    expect(find.byKey(const Key('settings.reorder.income')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings.reorder.income')));
    await tester.pumpAndSettle();

    expect(find.byType(ReorderableListView), findsOneWidget);
    expect(find.byKey(reorderHandle('cat-salary')), findsOneWidget);
    expect(find.byKey(reorderHandle('cat-groceries')), findsNothing);
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(find.byType(ReorderableListView), findsNothing);
  });

  testWidgets('moving Restaurants first: Réglages lists it first, incomes '
      'unchanged', (tester) async {
    _tallSurface(tester);
    await pumpApp(tester);

    await _moveRestaurantsFirst(tester);

    expect(onScreenOrder(tester, _expenses), _restaurantsFirst);
    expect(onScreenOrder(tester, _incomes), _incomes);
  });

  testWidgets('moving Restaurants first: the Ajout grid shows it first and '
      'the income grid is unchanged', (tester) async {
    _tallSurface(tester);
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    final beforeFirst = tester.getCenter(find.text('Courses'));
    final beforeSecond = tester.getCenter(find.text('Logement'));
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    await _moveRestaurantsFirst(tester);
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();

    // Restaurants takes the slot Courses had; Courses takes Logement's
    // (centers: the label is centered in its tile, whatever its width).
    expect(tester.getCenter(find.text('Restaurants')), beforeFirst);
    expect(tester.getCenter(find.text('Courses')), beforeSecond);

    await tester.tap(find.text('Revenu'));
    await tester.pumpAndSettle();
    expect(onScreenOrderByColumn(tester, _incomes), _incomes);
  });

  testWidgets('a new category is listed last of its type in Réglages', (
    tester,
  ) async {
    _tallSurface(tester);
    await pumpApp(tester);
    await _moveRestaurantsFirst(tester);

    await tester.tap(find.byKey(const Key('settings.addCategory.expense')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nom'), 'Animaux');
    await tester.pump();
    await tester.tap(find.text('Créer la catégorie'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(onScreenOrder(tester, [..._expenses, 'Animaux']), [
      ..._restaurantsFirst,
      'Animaux',
    ]);
  });

  testWidgets('in English the button reads Reorder', (tester) async {
    _tallSurface(tester);
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Reorder'), findsNWidgets(2));
  });
}
