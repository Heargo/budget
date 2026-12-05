import 'package:budget/ui/screens/operations/operations_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

const _bankLabel = 'Validée par la banque · créée depuis le relevé';
const _matchedLabel = 'Validée par la banque · liée à une transaction';

Finder _seal(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester);
  await _settle(tester);
}

Finder _inRow(String id, Finder f) =>
    find.descendant(of: find.byKey(Key('operations.row.$id')), matching: f);

void main() {
  testWidgets('Opérations: Carrefour City (matched) and Navigo (bank) show '
      'the seal instead of the text pill', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await _settle(tester);
    expect(find.byType(OperationsScreen), findsOneWidget);

    expect(_inRow('tx-09', _seal(_matchedLabel)), findsOneWidget);
    expect(_inRow('tx-09', find.text('Rapproché')), findsNothing);
    expect(_inRow('tx-04', _seal(_bankLabel)), findsOneWidget);
    expect(_inRow('tx-04', find.text('Banque')), findsNothing);
    expect(_inRow('tx-10', find.text('Manuel')), findsOneWidget);
    expect(_inRow('tx-10', _seal(_bankLabel)), findsNothing);
    expect(_inRow('tx-10', _seal(_matchedLabel)), findsNothing);
  });

  testWidgets('Accueil: the latest operations show 2 bank seals and 1 matched '
      'seal; only Manuel keeps a text pill', (tester) async {
    await _pump(tester);

    expect(_seal(_bankLabel), findsNWidgets(2));
    expect(_seal(_matchedLabel), findsOneWidget);
    expect(find.text('Banque'), findsNothing);
    expect(find.text('Rapproché'), findsNothing);
    expect(find.text('Manuel'), findsNWidgets(3));
  });
}
