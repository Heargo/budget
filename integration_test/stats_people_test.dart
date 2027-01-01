import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/joint_fixtures.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Statistiques → Personnes → attribuer une dépense à l\'autre → '
      'sa part augmente → mois passé', (tester) async {
    // The default 640x480 Xvfb screen hides most of the tab.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await demoDatabase();
    await setJointPeople(db);
    await pumpApp(tester, database: db);

    Future<void> tap(Finder finder) async {
      expect(finder, findsOneWidget);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder inKey(String key, String text) => find.descendant(
      of: find.byKey(Key(key)),
      matching: find.textContaining(text),
    );

    await tap(find.byTooltip('Statistiques'));
    await tap(find.byKey(const Key('stats.tab.people')));
    // 0,00 € for Léa, then the 21,00 € of Cinéma.
    expect(inKey('stats.people.row.other', '0,00'), findsOneWidget);

    await tap(find.byKey(const Key('stats.people.assign.tx-13.other')));

    expect(inKey('stats.people.row.other', '21,00'), findsOneWidget);

    await tap(find.byKey(const Key('stats.people.month.2026-10')));

    expect(inKey('stats.people.total', '0,00'), findsOneWidget);
    expect(find.byKey(const Key('stats.people.row.unset')), findsNothing);
    // Let the toast leave before the test ends.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
