import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/enable_banking_sync_setup.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/fake_secret_store.dart';
import '../../../helpers/pump_app.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  SyncBankServer server,
  FakeSecretStore store,
) => pumpApp(
  tester,
  overrides: [
    ...bankAccessOverrides(
      key: testBankingKey(),
      store: store,
      sharer: FakeCertificateSharer(),
    ),
    bankHttpClientProvider.overrideWithValue(server.client),
  ],
);

void main() {
  testWidgets('an active access shows no expiry', (tester) async {
    await _pump(tester, SyncBankServer(), connectedStore());
    await _openSettings(tester);

    expect(find.textContaining('Accès actif'), findsOneWidget);
    expect(find.text('Accès expiré'), findsNothing);
  });

  testWidgets('after a 401 during the sync the card asks to renew', (
    tester,
  ) async {
    final server = SyncBankServer()
      ..unauthorized.add('/accounts/acc-uid-1/transactions');
    await pumpApp(
      tester,
      overrides: [
        ...bankAccessOverrides(
          key: testBankingKey(),
          store: connectedStore(),
          sharer: FakeCertificateSharer(),
        ),
        bankHttpClientProvider.overrideWithValue(server.client),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BudgetApp)),
    );
    await tester.runAsync(
      () => expectLater(
        container.read(runSyncProvider)(),
        throwsA(isA<BankAuthExpired>()),
      ),
    );
    await _openSettings(tester);

    expect(find.text('Accès expiré'), findsOneWidget);
    expect(find.byKey(const Key('settings.bank.renew')), findsOneWidget);
    expect(find.textContaining('Accès actif'), findsNothing);
  });

  testWidgets('a valid_until in the past shows the access as expired', (
    tester,
  ) async {
    await _pump(
      tester,
      SyncBankServer(),
      connectedStore(validUntil: '2026-11-20T10:00:00Z'),
    );
    await _openSettings(tester);

    expect(find.text('Accès expiré'), findsOneWidget);
    expect(find.byKey(const Key('settings.bank.renew')), findsOneWidget);
    expect(find.textContaining('Accès actif'), findsNothing);
  });
}
