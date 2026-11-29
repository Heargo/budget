import 'package:budget/application/launch_sync.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/settings.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/enable_banking_sync_setup.dart';
import '../helpers/fake_secret_store.dart';
import '../helpers/pump_app.dart';

/// Launches the app logic on a connected bank whose last sync was [ago] before
/// the fixed clock (2026-11-27 10:00); null means never synchronized.
Future<({ProviderContainer container, SyncBankServer server, AppDatabase db})>
_setUp({
  Duration? ago,
  FakeSecretStore? store,
  bool authAccepted = true,
}) async {
  final db = await syncDatabase(openingCents: 250050);
  addTearDown(db.close);
  final server = SyncBankServer();
  final c = syncContainer(
    db: db,
    server: server,
    store: store ?? connectedStore(),
    authAccepted: authAccepted,
  );
  addTearDown(c.dispose);
  if (ago != null) {
    await c.read(bankSyncRepositoryProvider).setLastSync(testNow.subtract(ago));
  }
  return (container: c, server: server, db: db);
}

void main() {
  test('the launch sync is on by default', () async {
    final s = await _setUp();

    expect(await s.container.read(syncOnLaunchProvider.future), isTrue);
  });

  test('25 h since the last sync: the launch syncs', () async {
    final s = await _setUp(ago: const Duration(hours: 25));

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNotNull);
    expect(result!.imported, 4);
    expect(s.server.sent, isNotEmpty);
    expect(
      await s.container.read(bankSyncRepositoryProvider).lastSync(),
      testNow,
    );
  });

  test('23 h since the last sync: no sync at launch', () async {
    final s = await _setUp(ago: const Duration(hours: 23));

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNull);
    expect(s.server.sent, isEmpty);
    expect(
      await s.container.read(bankSyncRepositoryProvider).lastSync(),
      testNow.subtract(const Duration(hours: 23)),
    );
  });

  test('launch sync switched off: no sync even after 25 h', () async {
    final s = await _setUp(ago: const Duration(hours: 25));
    await s.container.read(syncOnLaunchProvider.future);
    await s.container.read(syncOnLaunchProvider.notifier).set(false);

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNull);
    expect(s.server.sent, isEmpty);
  });

  test('never synchronized with bank access configured: the launch '
      'syncs', () async {
    final s = await _setUp();

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNotNull);
    expect(s.server.sent, isNotEmpty);
    expect(
      await s.container.read(bankSyncRepositoryProvider).lastSync(),
      testNow,
    );
  });

  test('bank access not configured: no sync, no error', () async {
    final s = await _setUp(store: FakeSecretStore());

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNull);
    expect(s.server.sent, isEmpty);
  });

  test('AuthDenied at launch: no sync, no error, nothing written', () async {
    final s = await _setUp(ago: const Duration(hours: 25), authAccepted: false);

    final result = await s.container.read(launchSyncProvider.future);

    expect(result, isNull);
    expect(s.server.sent, isEmpty);
    expect(
      await s.container.read(bankSyncRepositoryProvider).pending(),
      isEmpty,
    );
    expect(
      await s.container.read(bankSyncRepositoryProvider).lastSync(),
      testNow.subtract(const Duration(hours: 25)),
    );
  });

  test('due scheduled payments are materialized before the bank '
      'reconciliation: the occurrence of 25 Nov is matched with the bank '
      'booking', () async {
    final s = await _setUp(ago: const Duration(hours: 25));
    await DriftScheduledPaymentRepository(s.db).upsert(
      ScheduledPayment(
        id: 'sp-bakery',
        accountId: syncAccountId,
        amount: const Money(-1234),
        categoryId: 'cat-groceries',
        label: 'Boulangerie',
        kind: ScheduledPaymentKind.bill,
        recurrence: Recurrence(
          start: DateTime(2026, 11, 25),
          interval: const Interval(1, IntervalUnit.month),
          end: const RecurrenceEnd.count(1),
        ),
        materializedThrough: DateTime(2026, 11, 24),
      ),
    );

    await s.container.read(launchSyncProvider.future);

    final entries =
        (await s.container.read(transactionRepositoryProvider).watchAll().first)
            .where((t) => t.scheduledPaymentId == 'sp-bakery')
            .toList();
    expect(entries, hasLength(1));
    expect(entries.single.source, TransactionSource.matched);
    expect(entries.single.bankReference, 'ref-1');
  });
}
