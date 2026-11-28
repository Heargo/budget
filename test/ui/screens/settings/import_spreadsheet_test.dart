import 'package:budget/application/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/import_fixtures.dart';
import '../../../helpers/pump_app.dart';

Future<FakeFileGateway> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final gateway = sampleImportGateway();
  await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(gateway)],
  );
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
  return gateway;
}

Finder _in(String key, String text) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.textContaining(text),
);

void main() {
  testWidgets('the sheet summarises the file: name, counts and period', (
    tester,
  ) async {
    await _openSheet(tester);

    expect(find.text('Importer depuis une autre app'), findsWidgets);
    expect(find.text('sample.xlsx'), findsOneWidget);
    expect(find.text('12 dépenses · 2 revenus · 2 virements'), findsOneWidget);
    expect(_in('import.period', '2026'), findsOneWidget);
  });

  testWidgets('accounts and categories show their proposed match', (
    tester,
  ) async {
    await _openSheet(tester);

    expect(_in('import.account.Principal', 'Nouveau compte'), findsOneWidget);
    expect(
      _in('import.account.Compte courant', 'Compte courant'),
      findsWidgets,
    );
    expect(_in('import.category.Courses', 'Courses'), findsWidgets);
    expect(_in('import.category.Voyage', 'Nouvelle catégorie'), findsOneWidget);
  });

  testWidgets('touching a match lists the existing accounts and "Nouveau '
      'compte"; choosing one updates the row', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.byKey(const Key('import.account.Principal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('import.choice.acc-current')), findsOneWidget);
    expect(find.byKey(const Key('import.choice.acc-joint')), findsOneWidget);
    expect(find.byKey(const Key('import.choice.acc-savings')), findsOneWidget);
    expect(find.byKey(const Key('import.choice.new')), findsOneWidget);
    expect(find.text('Nouveau compte'), findsWidgets);

    await tester.tap(find.byKey(const Key('import.choice.acc-joint')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('import.choice.new')), findsNothing);
    expect(_in('import.account.Principal', 'Compte joint'), findsOneWidget);
    expect(_in('import.account.Principal', 'Nouveau compte'), findsNothing);
  });

  testWidgets('a category match lists "Nouvelle catégorie" among the '
      'choices', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.byKey(const Key('import.category.Courses')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('import.choice.cat-groceries')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('import.choice.new')), findsOneWidget);
    expect(find.text('Nouvelle catégorie'), findsWidgets);
  });

  testWidgets('the switch shows the already entered count and drives the '
      'button', (tester) async {
    await _openSheet(tester);

    expect(
      find.text('Ignorer les opérations déjà saisies (1)'),
      findsOneWidget,
    );
    expect(find.text('Importer 15 opérations'), findsOneWidget);

    await tester.tap(find.byKey(const Key('import.skipEntered')));
    await tester.pumpAndSettle();

    expect(find.text('Importer 16 opérations'), findsOneWidget);
    expect(find.text('Importer 15 opérations'), findsNothing);
  });

  testWidgets('changing an account match updates the already entered '
      'count and the button', (tester) async {
    await _openSheet(tester);
    expect(
      find.text('Ignorer les opérations déjà saisies (1)'),
      findsOneWidget,
    );

    // "Carrefour City" no longer falls on the current account.
    await tester.tap(find.byKey(const Key('import.account.Compte courant')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('import.choice.acc-joint')));
    await tester.pumpAndSettle();

    expect(
      find.text('Ignorer les opérations déjà saisies (0)'),
      findsOneWidget,
    );
    expect(find.text('Importer 16 opérations'), findsOneWidget);
    expect(find.text('Importer 15 opérations'), findsNothing);
  });

  testWidgets('rejected rows are folded until touched', (tester) async {
    await _openSheet(tester);

    expect(_in('import.rejected', '1'), findsOneWidget);
    expect(find.textContaining('Dépenses:7'), findsNothing);

    await tester.tap(find.byKey(const Key('import.rejected')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Dépenses:7'), findsOneWidget);
  });

  testWidgets('Importer shows the message and the operations carry the '
      '"Importé" badge', (tester) async {
    await _openSheet(tester);

    await tester.tap(find.text('Importer 15 opérations'));
    await tester.pumpAndSettle();

    expect(find.text('15 opérations importées'), findsOneWidget);
    // Back to the home, as after a restore.
    expect(find.byKey(const Key('settings.back')), findsNothing);
    expect(find.text('Carrefour'), findsOneWidget);
    expect(find.text('Importé'), findsWidgets);
  });

  testWidgets('a second import of the same file offers "0 opération à '
      'importer"', (tester) async {
    await _openSheet(tester);
    await tester.tap(find.text('Importer 15 opérations'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.data.import')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.data.import')));
    await tester.pumpAndSettle();

    expect(find.text('0 opération à importer'), findsOneWidget);
  });
}
