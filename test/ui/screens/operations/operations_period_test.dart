import 'package:budget/ui/screens/operations/operations_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(Key('operations.row.$id'));

void main() {
  testWidgets('choosing the current week filters the list on that week', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _settle(tester);
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await _settle(tester);
    expect(_row('tx-01'), findsOneWidget);

    final button = find.descendant(
      of: find.byType(OperationsScreen),
      matching: find.byKey(const Key('home.month')),
    );
    await tester.tap(button);
    await _settle(tester);
    await tester.tap(find.byKey(const Key('period.unit.week')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('period.item.2026-11-23')));
    await _settle(tester);

    // The 26th (Carrefour City) and the 27th (Boulangerie), among others of
    // 23-29 Nov; nothing of the first half of the month.
    expect(_row('tx-09'), findsOneWidget);
    expect(_row('tx-10'), findsOneWidget);
    expect(_row('tx-14'), findsOneWidget);
    for (final id in ['tx-01', 'tx-02', 'tx-08']) {
      expect(_row(id), findsNothing, reason: id);
    }
    expect(
      find.descendant(of: button, matching: find.text('23–29 nov.')),
      findsOneWidget,
    );
  });
}
