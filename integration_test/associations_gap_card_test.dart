import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro › Associations › drawer › Lier : la carte Écart de '
      'solde passe de 3 / 2 / 5 à 2 / 2 / 4', (tester) async {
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

    Finder tile(String key, String count) => find.descendant(
      of: find.byKey(Key('sync.gap.acc-current.$key')),
      matching: find.text(count),
    );
    expect(tile('pending', '3'), findsOneWidget);
    expect(tile('unentered', '5'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sync.associations')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('associations.row.demo-k4')));
    await tester.pumpAndSettle();
    final drawer = find.byKey(const Key('associations.drawer'));
    Finder inDrawer(String text) =>
        find.descendant(of: drawer, matching: find.text(text));
    await tester.tap(inDrawer('Choisir une opération'));
    await tester.pumpAndSettle();
    await tester.tap(inDrawer('Le Petit Bistrot'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lier et corriger'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('associations.back')));
    await tester.pumpAndSettle();

    expect(tile('pending', '2'), findsOneWidget);
    expect(tile('absent', '2'), findsOneWidget);
    expect(tile('unentered', '4'), findsOneWidget);
  });
}
