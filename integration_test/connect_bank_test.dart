import 'package:budget/application/bank_connection.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/secret_store.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/bank_access_setup.dart';
import '../test/helpers/bank_connection_setup.dart';
import '../test/helpers/fake_secret_store.dart';
import '../test/helpers/pump_app.dart';

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Ajouter une banque → associer un compte', (
    tester,
  ) async {
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final server = FakeBankServer();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          ...bankConnectionOverrides(
            server: server,
            browser: FakeAuthBrowser(server),
            store: FakeSecretStore({
              SecretKeys.applicationId: testApplicationId,
            }),
          ),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await _tap(tester, const Key('settings.bank.add'));
    await tester.tap(find.text('Banque Exemple'));
    await tester.pumpAndSettle();
    await _tap(tester, const Key('bank.link.acc-uid-1'));
    await _tap(tester, const Key('bank.link.acc-uid-1.acc-current'));
    await _tap(tester, const Key('bank.link.save'));

    expect(
      find.textContaining('Accès actif · renouveler avant le'),
      findsOneWidget,
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BudgetApp)),
    );
    expect(await container.read(bankConnectionProvider).linkedAccounts(), {
      'acc-uid-1': 'acc-current',
    });
  });
}
