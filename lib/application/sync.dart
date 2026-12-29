import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/log_entry.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/reconciliation.dart';
import 'app_log.dart';
import 'bank_connection.dart';
import 'bank_links.dart';
import 'providers.dart';
import 'sharing_data.dart';

const _uuid = Uuid();

/// Days re-fetched before the last sync, to catch late bookings.
const _overlapDays = 7;

/// Look-back of the very first sync.
const _firstSyncDays = 30;

class SyncResult {
  const SyncResult({required this.imported});

  /// Number of bank transactions not seen before.
  final int imported;
}

/// Items waiting for a decision.
final openItemsProvider = StreamProvider<List<ReconciliationItem>>(
  (ref) => ref.watch(bankSyncRepositoryProvider).watchOpenItems(),
);

/// Date of the last sync, null before the first one.
final lastSyncProvider = AsyncNotifierProvider<LastSyncNotifier, DateTime?>(
  LastSyncNotifier.new,
);

class LastSyncNotifier extends AsyncNotifier<DateTime?> {
  @override
  Future<DateTime?> build() => ref.read(bankSyncRepositoryProvider).lastSync();

  void markSynced(DateTime date) => state = AsyncData(date);
}

/// Rules learned from the user's decisions.
final rulesProvider = FutureProvider<List<LearnedRule>>(
  (ref) => ref.watch(bankSyncRepositoryProvider).rules(),
);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Fetches the bank, auto-matches entries and refreshes the open items.
final runSyncProvider = Provider<Future<SyncResult> Function()>(
  (ref) => () async {
    final log = ref.read(appLogProvider);
    final timer = Stopwatch()..start();
    try {
      return await _runSync(ref, log, timer);
    } on Object catch (e) {
      await log.error(
        LogCategory.sync,
        'Sync failed: ${describeError(e)} in ${timer.elapsedMilliseconds} ms',
      );
      rethrow;
    }
  },
);

Future<SyncResult> _runSync(Ref ref, AppLog log, Stopwatch timer) async {
  final sync = ref.read(bankSyncRepositoryProvider);
  final entries = ref.read(transactionRepositoryProvider);
  final now = ref.read(clockProvider).now();
  final last = await sync.lastSync();
  final today = _day(now);
  final from = last == null
      ? today.subtract(const Duration(days: _firstSyncDays))
      : _day(last).subtract(const Duration(days: _overlapDays));

  final accountRepository = ref.read(accountRepositoryProvider);
  final known = {
    for (final a in await accountRepository.watchAll().first) a.id,
  };
  final source = ref.read(bankSourceProvider);
  final linked = await source.linkedAccountIds();
  final ids = [
    ...linked,
    for (final id in known)
      if (!linked.contains(id)) id,
  ];
  await log.info(LogCategory.sync, 'Sync started (${ids.length} accounts)');

  // Everything is fetched before anything is written: a failure midway
  // (refused authentication, 401) leaves the database untouched.
  final fetched = <BankTransaction>[];
  final bankBalances = <String, Money>{};
  try {
    for (final id in ids) {
      final bookings = await source.fetchTransactions(id, from, now);
      final balance = await source.fetchBalance(id);
      // A link to an account that no longer exists is not kept.
      if (!known.contains(id)) continue;
      fetched.addAll(bookings);
      if (balance != null) bankBalances[id] = balance;
    }
  } on BankAuthExpired {
    ref.read(bankAuthRejectedProvider.notifier).reject();
    rethrow;
  }

  var imported = 0;
  var matched = 0;
  await entries.inTransaction(() async {
    imported = await sync.importNew(fetched);
    await adoptSharedBankLines(ref);
    final manual = (await entries.watchAll().first)
        .where(
          (t) =>
              t.source == TransactionSource.manual ||
              t.source == TransactionSource.imported,
        )
        .toList();
    final result = reconcile(
      bank: await sync.pending(),
      manual: manual,
      rules: await sync.rules(),
      today: today,
    );
    matched = result.autoMatches.length;
    for (final match in result.autoMatches) {
      await linkBankTransaction(
        ref,
        match.bank.reference,
        match.manual.id,
        allowMismatch: true,
      );
    }
    final gaps = <ReconciliationItem>[];
    for (final entry in bankBalances.entries) {
      final app = await accountRepository.watchBalance(entry.key).first;
      if (app != entry.value) {
        gaps.add(
          BalanceGapItem(
            accountId: entry.key,
            bankBalance: entry.value,
            appBalance: app,
          ),
        );
      }
    }
    await sync.replaceOpenItems(gaps);
    await sync.setLastSync(now);
  });
  ref.invalidate(openItemsProvider);
  ref.read(lastSyncProvider.notifier).markSynced(now);
  await log.info(
    LogCategory.sync,
    'Sync finished: imported $imported, matched $matched '
    'in ${timer.elapsedMilliseconds} ms',
  );
  return SyncResult(imported: imported);
}

/// A new entry of source bank mirroring [bank].
Transaction entryFromBank(
  BankTransaction bank, {
  String? categoryId,
  String? transferId,
}) => Transaction(
  id: _uuid.v4(),
  accountId: bank.accountId,
  date: _day(bank.bookingDate),
  amount: bank.amount,
  categoryId: categoryId,
  label: bank.rawLabel,
  source: TransactionSource.bank,
  transferId: transferId,
  bankReference: bank.reference,
);
