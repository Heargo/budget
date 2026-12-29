import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Finder _badge(String id) => find.byKey(Key('accounts.card.$id.savings'));

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

Future<void> _toggleKind(WidgetTester tester, String mode) async {
  final option = find.byKey(Key('account.$mode'));
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

Future<void> _editJoint(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('account.edit.acc-joint')));
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Enregistrer'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Enregistrer'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('only the Livret A card carries the savings badge', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    expect(_badge(DemoData.savingsAccountId), findsOneWidget);
    expect(_badge(DemoData.currentAccountId), findsNothing);
    expect(_badge(DemoData.jointAccountId), findsNothing);
  });

  testWidgets('switching Compte joint to Épargne shows the badge, switching '
      'back to Joint removes it', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await _editJoint(tester);
    await _toggleKind(tester, 'savings');
    await _save(tester);
    expect(_badge(DemoData.jointAccountId), findsOneWidget);

    await _editJoint(tester);
    await _toggleKind(tester, 'joint');
    await _save(tester);
    expect(_badge(DemoData.jointAccountId), findsNothing);
  });
}
