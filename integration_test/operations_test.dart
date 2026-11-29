import 'dart:ui' show Offset, Size;

import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Accueil → Tout voir → recherche « boulangerie » → balayer → '
      'confirmer → supprimée', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('home.operations.all')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('operations.search')),
      'boulangerie',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('operations.row.tx-10')), findsOneWidget);
    expect(find.byKey(const Key('operations.row.tx-03')), findsNothing);

    await tester.drag(
      find.byKey(const Key('operations.row.tx-10')),
      const Offset(-600, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette opération ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('operations.row.tx-10')), findsNothing);
    expect(find.text('Aucune opération'), findsOneWidget);
  });
}
