import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/reconciliation/reconciliation.dart';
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
  const ResolvedItem(this.item, this.decision);

  final ReconciliationItem item;
  final ReconciliationDecision decision;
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
    final sync = ref.read(bankSyncRepositoryProvider);
    final entries = ref.read(transactionRepositoryProvider);
    final now = ref.read(clockProvider).now();
    final last = await sync.lastSync();
    final today = _day(now);
    final from = last == null
        ? today.subtract(const Duration(days: _firstSyncDays))
        : _day(last).subtract(const Duration(days: _overlapDays));

    final accounts = await ref.read(accountRepositoryProvider).watchAll().first;
    final source = ref.read(bankSourceProvider);
    var imported = 0;
    for (final account in accounts) {
      final fetched = await source.fetchTransactions(account.id, from, now);
      imported += await sync.importNew(fetched);
    }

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
    for (final match in result.autoMatches) {
      await _match(ref, match.manual, match.bank);
    }
    await sync.replaceOpenItems(result.items);
    await sync.setLastSync(now);
    ref.invalidate(openItemsProvider);
    ref.read(lastSyncProvider.notifier).markSynced(now);
    return SyncResult(imported: imported);
  },
);

Future<void> _match(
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

Transaction _fromBank(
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
                _fromBank(bank, categoryId: categoryId ?? suggestedCategoryId),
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
              await _match(ref, manual, bank, takeAmount: true);
            case (
              AmountMismatchItem(:final bank, :final manual),
              ReconciliationDecision.keepEntry,
            ):
              await _match(ref, manual, bank);
            case (
              LabelToLinkItem(:final bank, :final candidates),
              ReconciliationDecision.link ||
                  ReconciliationDecision.linkAndLearn,
            ):
              final entry = candidates.first;
              await _match(ref, entry, bank);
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
              await entries.add(_fromBank(outgoing, transferId: transferId));
              await entries.add(_fromBank(incoming, transferId: transferId));
              await sync.settle(outgoing);
              await sync.settle(incoming);
            case (MissingEntryItem(), ReconciliationDecision.paidInCash):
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
