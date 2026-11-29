import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('home settings button shows the sliders icon, not the gear', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('home.settings')),
        matching: find.byIcon(Icons.tune_rounded),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.settings_rounded), findsNothing);
  });

  testWidgets('home settings button opens Réglages', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('home.settings')));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses · 8'), findsOneWidget);
  });

  testWidgets('home sync button opens the Synchro tab', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byKey(const Key('home.sync')));
    await tester.pumpAndSettle();

    expect(find.text('Régularisation'), findsOneWidget);
    expect(find.text('Dépenses du mois'), findsNothing);
  });

  testWidgets('home round buttons are semantic buttons of at least 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);

    for (final key in ['home.settings', 'home.sync']) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Réglages')),
      matchesSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Synchro')),
      matchesSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
