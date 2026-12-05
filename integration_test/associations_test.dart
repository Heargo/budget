import 'package:budget/application/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/bank_links_setup.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Synchro › Associations › Non saisies › la ligne CB SNCF CONNECT '
      'PARIS est là', (tester) async {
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
    expect(find.text('6 non saisies'), findsOneWidget);

    await tester.tap(find.text('Non saisies'));
    await tester.pumpAndSettle();
    expect(find.text('CB SNCF CONNECT PARIS'), findsOneWidget);
    expect(find.text('CB CARREFOUR CITY 25/11'), findsNothing);
    expect(bank.calls, 0);
  });
}
