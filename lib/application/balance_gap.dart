import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/model/category.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/bank_status.dart';
import '../domain/reconciliation/reconciliation.dart';
import 'associations.dart';
import 'bank_links.dart';
import 'entry.dart';
import 'providers.dart';
import 'sync.dart';

/// The label of the operation that aligns an account on the bank.
const defaultAdjustmentLabel = 'Ajustement de solde';

/// The Balance gap card of one account: what the bank says, what the app says
/// and what still explains the difference.
class BalanceGapCard {
  const BalanceGapCard({
    required this.accountId,
    required this.bankBalance,
    required this.appBalance,
    required this.pending,
    required this.absent,
    required this.unentered,
    this.adjustment,
  });

  final String accountId;

  /// The balance the bank gave at the last sync.
  final Money bankBalance;

  /// The balance of the app, live.
  final Money appBalance;

  /// Entries waiting for the bank, entries the bank does not know and bank
  /// transactions with no entry, for this account.
  final int pending;
  final int absent;
  final int unentered;

  /// The adjustment created from the card this session, once done.
  final Money? adjustment;

  /// What the app shows more than the bank (negative: less).
  Money get gap => appBalance - bankBalance;
}

/// The adjustments created this session, by account.
final _adjustmentsProvider =
    NotifierProvider<_AdjustmentsNotifier, Map<String, Money>>(
      _AdjustmentsNotifier.new,
    );

class _AdjustmentsNotifier extends Notifier<Map<String, Money>> {
  @override
  Map<String, Money> build() => const {};

  void set(String accountId, Money? amount) {
    final next = {...state};
    if (amount == null) {
      next.remove(accountId);
    } else {
      next[accountId] = amount;
    }
    state = next;
  }
}

/// One card per open balance gap, recomputed at each link, addition,
/// correction or adjustment.
final balanceGapCardsProvider = StreamProvider<List<BalanceGapCard>>((
  ref,
) async* {
  final items = await ref.watch(openItemsProvider.future);
  final entries = await ref.watch(transactionsProvider.future);
  final history = await ref.watch(bankHistoryProvider.future);
  final adjustments = ref.watch(_adjustmentsProvider);
  final now = ref.watch(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  final cards = <BalanceGapCard>[];
  for (final item in items) {
    if (item is! BalanceGapItem) continue;
    final id = item.accountId;
    final app = await ref.watch(accountBalanceProvider(id).future);
    final counts = bankCounts(entries.where((e) => e.accountId == id), [
      for (final h in history)
        if (h.bank.accountId == id) h.bank,
    ], today: today);
    cards.add(
      BalanceGapCard(
        accountId: id,
        bankBalance: item.bankBalance,
        appBalance: app,
        pending: counts.pending,
        absent: counts.absent,
        unentered: counts.unentered,
        adjustment: adjustments[id],
      ),
    );
  }
  yield cards;
});

/// What the Synchro header and the tab badge count: the bank transactions not
/// entered and the Balance gap cards still showing a gap.
final syncToReviewCountProvider = Provider<int>((ref) {
  final unentered =
      ref
          .watch(associationsProvider(const AssociationsFilter()))
          .value
          ?.unenteredAll ??
      0;
  final cards = ref.watch(balanceGapCardsProvider).value ?? const [];
  return unentered + cards.where((c) => c.gap.cents != 0).length;
});

/// Creates the operation of today that aligns the account on the bank
/// balance: Divers when the app shows more, Autre revenu when it shows less.
/// Returns the undo.
final adjustBalanceGapProvider =
    Provider<Future<Undo> Function(String accountId, {String label})>(
      (ref) => (accountId, {label = defaultAdjustmentLabel}) async {
        final sync = ref.read(bankSyncRepositoryProvider);
        final entries = ref.read(transactionRepositoryProvider);
        final item = (await sync.watchOpenItems().first)
            .whereType<BalanceGapItem>()
            .where((i) => i.accountId == accountId)
            .firstOrNull;
        if (item == null) throw TransactionNotFound(accountId);
        final app = await ref
            .read(accountRepositoryProvider)
            .watchBalance(accountId)
            .first;
        final amount = item.bankBalance - app;
        final categories = await ref
            .read(categoryRepositoryProvider)
            .watchAll()
            .first;
        final now = ref.read(clockProvider).now();
        final id = const Uuid().v4();
        await entries.add(
          Transaction(
            id: id,
            accountId: accountId,
            date: DateTime(now.year, now.month, now.day),
            amount: amount,
            categoryId: fallbackCategory(amount, categories)?.id,
            label: label,
            source: TransactionSource.adjustment,
          ),
        );
        ref.read(_adjustmentsProvider.notifier).set(accountId, amount);
        return () async {
          await entries.delete(id);
          ref.read(_adjustmentsProvider.notifier).set(accountId, null);
        };
      },
    );

/// The category the adjustment of [amount] would be filed under.
final adjustmentCategoryProvider = Provider.family<Category?, Money>(
  (ref, amount) =>
      fallbackCategory(amount, ref.watch(categoriesProvider).value ?? const []),
);
