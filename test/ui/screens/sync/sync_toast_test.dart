import 'package:budget/application/app_log.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/settings.dart';
import 'package:budget/data/repositories/drift_settings_repository.dart';
import 'package:budget/domain/log_entry.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/bank_access_setup.dart';
import '../../../helpers/enable_banking_sync_setup.dart';
import '../../../helpers/failing_banking_key.dart';
import '../../../helpers/fake_certificate_sharer.dart';
import '../../../helpers/pump_app.dart';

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

Future<void> _syncFrom(
  WidgetTester tester, {
  required SyncBankServer server,
  bool failingKey = false,
}) async {
  final db = (await tester.runAsync(() => syncDatabase(openingCents: 250050)))!;
  // No sync at launch: the button's sync is the first one, so it imports
  // the four recorded transactions.
  await tester.runAsync(
    () => DriftSettingsRepository(db).set(syncOnLaunchSettingKey, 'false'),
  );
  await pumpApp(
    tester,
    database: db,
    overrides: [
      secretStoreProvider.overrideWithValue(connectedStore()),
      certificateSharerProvider.overrideWithValue(FakeCertificateSharer()),
      bankingKeyProvider.overrideWithValue(
        failingKey ? PlatformFailingKey() : testBankingKey(),
      ),
      bankHttpClientProvider.overrideWithValue(server.client),
    ],
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Synchro').last);
  await _settle(tester);
  await tester.tap(find.text('Synchroniser maintenant'));
  await _settle(tester);
}

Future<List<LogEntry>> _journal(WidgetTester tester) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(BudgetApp)),
  );
  return (await tester.runAsync(
    () => container.read(appLogProvider).entries(),
  ))!;
}

void main() {
  testWidgets('a PlatformException of the key shows an error toast and '
      'journals its code', (tester) async {
    await _syncFrom(tester, server: SyncBankServer(), failingKey: true);

    expect(find.text('Erreur inattendue'), findsOneWidget);
    final errors = (await _journal(tester))
        .where((e) => e.level == LogLevel.error);
    expect(errors.where((e) => e.message.contains(failingKeyCode)), isNotEmpty);
    expect(errors.where((e) => e.message.contains(failingKeyDetail)), isEmpty);
  });

  testWidgets('a refused session (401) says the access expired', (
    tester,
  ) async {
    final server = SyncBankServer()
      ..unauthorized.add('/accounts/acc-uid-1/transactions');

    await _syncFrom(tester, server: server);

    expect(find.text('Accès bancaire expiré'), findsOneWidget);
  });

  testWidgets('a successful sync toasts the number of imported operations', (
    tester,
  ) async {
    await _syncFrom(tester, server: SyncBankServer());

    expect(find.text('4 opérations importées'), findsOneWidget);
  });
}
