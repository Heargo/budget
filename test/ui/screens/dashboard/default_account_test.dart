import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/default_account_fixtures.dart';
import '../../../helpers/pump_app.dart';

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

void main() {
  testWidgets('"Accueil ouvert sur" = default account: the app launches '
      'filtered on Joint, home and Statistiques', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester, homeOnDefault: true);
    await pumpApp(tester, database: db);

    expect(
      _container(tester).read(accountFilterProvider),
      const AccountFilter.account(DemoData.jointAccountId),
    );
    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Compte joint'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with "all" (default) the launch filter is Tous les comptes '
      'even if a default account is set', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester);
    await pumpApp(tester, database: db);

    expect(
      _container(tester).read(accountFilterProvider),
      const AccountFilter.all(),
    );
    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Tous les comptes'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the pills still change the filter after launch', (tester) async {
    final db = await demoDatabaseWithJointDefault(tester, homeOnDefault: true);
    await pumpApp(tester, database: db);

    await tester.tap(find.text('Tous les comptes'));
    await tester.pumpAndSettle();

    expect(
      _container(tester).read(accountFilterProvider),
      const AccountFilter.all(),
    );
  });
}
