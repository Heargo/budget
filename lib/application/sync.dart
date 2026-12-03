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
import 'providers.dart';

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

/// What the user decides for a reconciliation item.
enum ReconciliationDecision {
  add,
  ignore,
  correctToBank,
  keepEntry,
  link,
  linkAndLearn,
  linkAsTransfer,
  separate,
  paidInCash,
  deleteEntry,
  acknowledge,
  explained,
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

/// An item the user settled during this session, kept to be shown as done.
class ResolvedItem {
  const ResolvedItem(this.item, this.decision, {this.pendingCount = 0});

  final ReconciliationItem item;
  final ReconciliationDecision decision;

  /// Entries still waiting for the bank when a balance gap was explained.
  final int pendingCount;
}

final resolvedItemsProvider =
    NotifierProvider<ResolvedItemsNotifier, List<ResolvedItem>>(
      ResolvedItemsNotifier.new,
    );

class ResolvedItemsNotifier extends Notifier<List<ResolvedItem>> {
  @override
  List<ResolvedItem> build() => const [];

  void add(ResolvedItem resolved) => state = [resolved, ...state];
}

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
    final paidInCash = await sync.paidInCashEntryIds();
    final manual = (await entries.watchAll().first)
        .where(
          (t) =>
              (t.source == TransactionSource.manual ||
                  t.source == TransactionSource.imported) &&
              !paidInCash.contains(t.id),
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
      await matchEntryToBank(ref, match.manual, match.bank);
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
    await sync.replaceOpenItems([...result.items, ...gaps]);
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

/// Links [entry] to [bank] (taking its amount when [takeAmount]) and settles
/// the bank transaction.
Future<void> matchEntryToBank(
  Ref ref,
  Transaction entry,
  BankTransaction bank, {
  bool takeAmount = false,
}) async {
  await ref
      .read(transactionRepositoryProvider)
      .update(
        Transaction(
          id: entry.id,
          accountId: entry.accountId,
          date: entry.date,
          amount: takeAmount ? bank.amount : entry.amount,
          categoryId: entry.categoryId,
          label: entry.label,
          source: TransactionSource.matched,
          transferId: entry.transferId,
          scheduledPaymentId: entry.scheduledPaymentId,
          bankReference: bank.reference,
        ),
      );
  await ref.read(bankSyncRepositoryProvider).settle(bank);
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

/// Applies [decision] to [item]: the effect on the ledger, then the item is
/// closed. [categoryId] files an added bank transaction.
final resolveItemProvider =
    Provider<
      Future<void> Function(
        ReconciliationItem,
        ReconciliationDecision, {
        String? categoryId,
      })
    >(
      (ref) => (item, decision, {categoryId}) async {
        final sync = ref.read(bankSyncRepositoryProvider);
        final entries = ref.read(transactionRepositoryProvider);
        await entries.inTransaction(() async {
          switch ((item, decision)) {
            case (
              NewTransactionItem(:final bank, :final suggestedCategoryId),
              ReconciliationDecision.add,
            ):
              await entries.add(
                entryFromBank(
                  bank,
                  categoryId: categoryId ?? suggestedCategoryId,
                ),
              );
              await sync.settle(bank);
            case (
              NewTransactionItem(:final bank),
              ReconciliationDecision.ignore,
            ):
              await sync.settle(bank, ignored: true);
            case (
              AmountMismatchItem(:final bank, :final manual),
              ReconciliationDecision.correctToBank,
            ):
              await matchEntryToBank(ref, manual, bank, takeAmount: true);
            case (
              AmountMismatchItem(:final bank, :final manual),
              ReconciliationDecision.keepEntry,
            ):
              await matchEntryToBank(ref, manual, bank);
            case (
              LabelToLinkItem(:final bank, :final candidates),
              ReconciliationDecision.link ||
                  ReconciliationDecision.linkAndLearn,
            ):
              final entry = candidates.first;
              await matchEntryToBank(ref, entry, bank);
              if (decision == ReconciliationDecision.linkAndLearn &&
                  entry.categoryId != null) {
                await sync.addRule(
                  LearnedRule(
                    pattern: normalizeLabel(bank.rawLabel),
                    categoryId: entry.categoryId!,
                  ),
                );
              }
            case (
              InternalTransferItem(:final outgoing, :final incoming),
              ReconciliationDecision.linkAsTransfer ||
                  ReconciliationDecision.separate,
            ):
              final transferId =
                  decision == ReconciliationDecision.linkAsTransfer
                  ? _uuid.v4()
                  : null;
              await entries.add(
                entryFromBank(outgoing, transferId: transferId),
              );
              await entries.add(
                entryFromBank(incoming, transferId: transferId),
              );
              await sync.settle(outgoing);
              await sync.settle(incoming);
            case (MissingEntryItem(), ReconciliationDecision.paidInCash):
              break;
            case (
              BalanceGapItem(),
              ReconciliationDecision.acknowledge ||
                  ReconciliationDecision.explained,
            ):
              break;
            case (
              MissingEntryItem(:final manual),
              ReconciliationDecision.deleteEntry,
            ):
              await entries.delete(manual.id);
            default:
              throw ArgumentError('$decision does not apply to $item');
          }
          await sync.closeItem(item, decision.name);
        });
        ref.invalidate(openItemsProvider);
        ref.invalidate(rulesProvider);
      },
    );
