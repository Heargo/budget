import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/default_account_fixtures.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('Comptes opens on Compte joint when it is the default '
      'account', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    expect(find.text('Programmés · Compte joint'), findsOneWidget);
    expect(find.text('Programmés · Compte courant'), findsNothing);
  });

  testWidgets('Comptes opens on Compte courant without a default account', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    expect(find.text('Programmés · Compte courant'), findsOneWidget);
  });

  testWidgets('tapping another card still changes the selection', (
    tester,
  ) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Livret A'));
    await tester.pumpAndSettle();

    expect(find.text('Programmés · Livret A'), findsOneWidget);
  });
}
