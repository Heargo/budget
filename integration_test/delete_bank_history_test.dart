import 'package:budget/application/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/bank_links_setup.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro › Associations › corbeille › période › Supprimer › '
      'avertissement : la liste se vide pour la période, Annuler la remet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bank = ForbiddenBankSource();
    await pumpApp(
      tester,
      overrides: [bankSourceProvider.overrideWithValue(bank)],
    );

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync.associations')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('associations.row.demo-k1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('associations.purge')));
    await tester.pumpAndSettle();
    expect(find.text('21 transactions bancaires'), findsOneWidget);
    await tester.tap(find.byKey(const Key('associations.purge.confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer 21 transactions bancaires ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('associations.purge.confirm')), findsNothing);
    expect(
      find.text("21 transactions supprimées de l'historique"),
      findsOneWidget,
    );
    expect(find.byKey(const Key('associations.row.demo-k1')), findsNothing);
    expect(find.byKey(const Key('associations.row.demo-k3')), findsNothing);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('associations.row.demo-k1')), findsOneWidget);
    expect(find.byKey(const Key('associations.row.demo-k3')), findsOneWidget);
    expect(bank.calls, 0);
  });
}
