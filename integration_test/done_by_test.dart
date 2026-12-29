import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/joint_fixtures.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Comptes → Compte courant devient joint → dépense faite par '
      'Léa → sa pastille dans Opérations', (tester) async {
    // The default 640x480 Xvfb screen hides most of the sheet and lists.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('Comptes'));
    await tap(find.byKey(const Key('account.edit.acc-current')));
    await tap(find.byKey(const Key('account.joint')));
    await tester.enterText(find.byKey(const Key('account.person.me')), 'Hugo');
    await tester.enterText(
      find.byKey(const Key('account.person.other')),
      'Léa',
    );
    await tap(find.text('Enregistrer'));

    await tap(find.byTooltip('Accueil'));
    await tap(find.byTooltip('Ajouter une opération'));
    await tester.enterText(find.byKey(const Key('add.amount')), '12,50');
    await tester.pumpAndSettle();
    await tap(find.byKey(const Key('add.who.other')));
    await tap(find.byKey(const Key('add.save')));

    await tap(find.byKey(const Key('home.operations.all')));

    expect(doneBy('Léa'), findsOneWidget);
    expect(
      find.descendant(of: doneBy('Léa'), matching: find.text('L')),
      findsOneWidget,
    );
  });
}
