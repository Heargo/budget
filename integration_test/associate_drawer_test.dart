import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CB SUMUP › Choisir une opération › Le Petit Bistrot › Lier et '
      'corriger : la ligne est liée, Le Petit Bistrot vaut −54,00 €', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync.associations')));
    await tester.pumpAndSettle();

    final row = find.byKey(const Key('associations.row.demo-k4'));
    expect(
      find.descendant(
        of: row,
        matching: find.text("Courant · non saisie dans l'app"),
      ),
      findsOneWidget,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();

    final drawer = find.byKey(const Key('associations.drawer'));
    Finder inDrawer(String text) =>
        find.descendant(of: drawer, matching: find.text(text));
    expect(inDrawer('Transaction bancaire'), findsOneWidget);
    await tester.tap(inDrawer('Choisir une opération'));
    await tester.pumpAndSettle();
    await tester.tap(inDrawer('Le Petit Bistrot'));
    await tester.pumpAndSettle();
    expect(find.text('Montants différents'), findsOneWidget);
    await tester.tap(find.text('Lier et corriger'));
    await tester.pumpAndSettle();

    expect(drawer, findsNothing);
    expect(
      find.text('« Le Petit Bistrot » liée · montant corrigé à −54,00 €'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: row,
        matching: find.text('Courant · Le Petit Bistrot'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('associations.back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Accueil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await tester.pumpAndSettle();

    final bistro = find.byKey(const Key('operations.row.tx-15'));
    expect(bistro, findsOneWidget);
    expect(
      find.descendant(of: bistro, matching: find.text('−54,00 €')),
      findsOneWidget,
    );
  });
}
