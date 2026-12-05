import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bank_fixtures.dart';
import 'pump_app.dart';

/// A bank source replaying `test/fixtures/bank/five_cases.json`.
FakeBankSource fiveCasesSource() =>
    FakeBankSource(transactions: loadBankFixture('five_cases'));

/// The demo database plus the three manual entries of the five cases
/// (Le Petit Bis 45,00, Musique 10,99, Coiffeur 25,00), already synced once
/// at [syncedAt] (default: the test day, 10:00) against [source]: the
/// Boulangerie matched automatically, nothing else decided for the user.
Future<AppDatabase> syncedDemoDatabase({
  required FakeBankSource source,
  DateTime? syncedAt,
}) async {
  final db = await syncDemoDatabase();
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(syncedAt ?? testNow)),
      bankSourceProvider.overrideWithValue(source),
    ],
  );
  final repo = container.read(transactionRepositoryProvider);
  Future<void> manual(
    String id,
    int day,
    int cents,
    String category,
    String label,
  ) => repo.add(
    Transaction(
      id: id,
      accountId: DemoData.currentAccountId,
      date: DateTime(2026, 11, day),
      amount: Money(cents),
      categoryId: 'cat-$category',
      label: label,
      source: TransactionSource.manual,
    ),
  );
  await manual('man-bis', 25, -4500, 'restaurants', 'Le Petit Bis');
  await manual('man-music', 24, -1099, 'subscriptions', 'Musique');
  await manual('man-hair', 20, -2500, 'health', 'Coiffeur');
  await container.read(runSyncProvider)();
  container.dispose();
  return db;
}

/// Removes from [db] the manual operations the mockup history adds to the
/// demo (Le Petit Bistrot, Spotify, Monoprix, Salle de sport, Courses drive,
/// the transfer to the Livret A): the sync scenarios start from the
/// Boulangerie as the only manual entry.
Future<void> dropMockupHistoryEntries(AppDatabase db) async {
  final repo = DriftTransactionRepository(db);
  for (final id in [
    'tx-15',
    'tx-16',
    'tx-18',
    'tx-19',
    'tx-20',
    'tx-21',
    'tx-21b',
  ]) {
    await repo.delete(id);
  }
}

/// The demo database without the operations of [dropMockupHistoryEntries].
Future<AppDatabase> syncDemoDatabase() async {
  final db = await demoDatabase();
  await dropMockupHistoryEntries(db);
  return db;
}
