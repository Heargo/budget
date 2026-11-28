import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

Future<void> _pumpHome(WidgetTester tester, {int? courantBudget}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(
    () => setAccountBudget(db, DemoData.currentAccountId, courantBudget),
  );
  await pumpApp(tester, database: db);
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Finder _textMatching(RegExp re) => find.byWidgetPredicate(
  (w) => w is Text && w.data != null && re.hasMatch(w.data!),
);

void main() {
  testWidgets('Courant filter with a 2 000 EUR budget: "sur 2 000 € de budget" '
      'and 87 % (1 732,27 spent)', (tester) async {
    await _pumpHome(tester, courantBudget: 200000);

    await tester.tap(find.text('Courant'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('sur 2 000 € de budget'), findsOneWidget);
    expect(_textMatching(RegExp(r'^87\s?%$')), findsOneWidget);
  });

  testWidgets('Joint has no budget: it keeps "sur 2 450 € de budget"', (
    tester,
  ) async {
    await _pumpHome(tester, courantBudget: 200000);

    await tester.tap(find.text('Joint'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('sur 2 450 € de budget'), findsOneWidget);
  });

  testWidgets('without any account budget the home keeps 2 450 EUR', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('sur 2 450 € de budget'), findsOneWidget);
  });
}
