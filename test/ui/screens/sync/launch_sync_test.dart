import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/secure/fake_banking_key.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../fixtures/keys/test_keys.dart';
import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/enable_banking_sync_setup.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/pump_app.dart';

/// A fake key that counts how many times the app asked to sign.
class _CountingKey extends FakeBankingKey {
  _CountingKey({super.authAccepted})
    : super(
        privateKeyPem: testPrivateKeyPem,
        certificatePem: testCertificatePem,
      );

  int signCount = 0;

  @override
  Future<List<int>> sign(List<int> bytes) {
    signCount++;
    return super.sign(bytes);
  }
}

/// Lets Drift's real-time work finish, then settles the frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Mounts the app on a connected bank last synchronized on 20 Nov 10:00
/// (more than 24 h before the test day).
Future<SyncBankServer> _launch(
  WidgetTester tester, {
  required _CountingKey key,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync<AppDatabase>(() async {
    final db = await syncDatabase(openingCents: 250050);
    final c = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    await c
        .read(bankSyncRepositoryProvider)
        .setLastSync(DateTime(2026, 11, 20, 10));
    c.dispose();
    return db;
  }))!;
  final server = SyncBankServer();
  await pumpApp(
    tester,
    database: db,
    overrides: [
      ...bankAccessOverrides(
        key: key,
        store: connectedStore(),
        sharer: FakeCertificateSharer(),
      ),
      bankHttpClientProvider.overrideWithValue(server.client),
    ],
  );
  await _settle(tester);
  return server;
}

void main() {
  testWidgets('AuthDenied at launch: no sync, no error, the home is '
      'displayed', (tester) async {
    final key = _CountingKey(authAccepted: false);

    final server = await _launch(tester, key: key);

    expect(key.signCount, greaterThan(0));
    expect(server.sent, isEmpty);
    expect(tester.takeException(), isNull);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('Synchronisation impossible'), findsNothing);
  });

  testWidgets('after a refused authentication, Régularisation shows the '
      'date of the last sync and the sync button', (tester) async {
    final key = _CountingKey(authAccepted: false);
    await _launch(tester, key: key);
    expect(key.signCount, greaterThan(0));

    await tester.tap(find.byTooltip('Synchro').last);
    await _settle(tester);

    expect(find.text('Régularisation'), findsOneWidget);
    expect(find.text('Dernière synchro 20 nov. 10:00'), findsOneWidget);
    expect(find.text('Synchroniser maintenant'), findsOneWidget);
  });

  testWidgets('accepted authentication at launch (last sync 7 days ago): the '
      'sync runs and the home is displayed', (tester) async {
    final key = _CountingKey();

    final server = await _launch(tester, key: key);

    expect(server.paths, contains('/accounts/acc-uid-1/transactions'));
    expect(tester.takeException(), isNull);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    await tester.tap(find.byTooltip('Synchro').last);
    await _settle(tester);
    expect(find.text("Dernière synchro aujourd'hui 10:00"), findsOneWidget);
  });
}
