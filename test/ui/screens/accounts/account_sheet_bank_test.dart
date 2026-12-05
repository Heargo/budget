import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('the sheet of the linked account Courant no longer offers '
      'Pointer avec la banque', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bank = DemoBankSource();
    expect(
      await tester.runAsync(bank.linkedAccountIds),
      contains('acc-current'),
    );
    await pumpApp(
      tester,
      overrides: [bankSourceProvider.overrideWithValue(bank)],
    );
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('account.edit.acc-current')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Modifier le compte'), findsOneWidget);
    expect(find.text('Pointer avec la banque'), findsNothing);
    expect(find.byKey(const Key('account.pointWithBank')), findsNothing);
  });
}
