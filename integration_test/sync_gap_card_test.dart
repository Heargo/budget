import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro › Corriger l\'écart › Créer l\'ajustement : les soldes '
      'de l\'app et de la banque sont identiques, l\'opération est dans '
      'Opérations', (tester) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      overrides: [bankSourceProvider.overrideWithValue(DemoBankSource())],
    );

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Synchroniser maintenant'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "L'app affiche 84,60 € de plus que la banque. Associez les "
        "transactions pour l'expliquer, ou corrigez l'écart.",
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text("Corriger l'écart"));
    await tester.tap(find.text("Corriger l'écart"));
    await tester.pumpAndSettle();
    expect(find.text("Corriger l'écart ?"), findsOneWidget);
    await tester.tap(find.text("Créer l'ajustement"));
    await tester.pumpAndSettle();

    expect(
      find.text("Les soldes de l'app et de la banque sont identiques."),
      findsOneWidget,
    );
    expect(find.text('Écart corrigé · ajustement de −84,60 €'), findsOneWidget);

    await tester.tap(find.byTooltip('Accueil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await tester.pumpAndSettle();
    expect(find.text('Ajustement de solde'), findsWidgets);
  });
}
