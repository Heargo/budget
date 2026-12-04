import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/gap_review.dart';
import '../domain/reconciliation/reconciliation.dart';
import 'providers.dart';
import 'sync.dart';

/// Days of difference tolerated between an entry and its bank transaction.
const _defaultToleranceDays = 7;

/// What the review screen shows for one account and period.
class GapReviewState {
  const GapReviewState({
    required this.review,
    required this.breakdown,
    required this.appBalance,
    required this.bankBalance,
    required this.from,
    required this.toleranceDays,
    required this.canGoBack,
    required this.ignoredReferences,
    required this.entries,
    required this.bank,
  });

  final GapReview review;
  final GapBreakdown breakdown;
  final Money appBalance;
  final Money bankBalance;
  final DateTime from;
  final int toleranceDays;

  /// False once the bank returned nothing earlier than the last month added.
  final bool canGoBack;

  /// References of the bank transactions ignored at sync.
  final Set<String> ignoredReferences;

  /// Every entry of the account, adjustments apart, whatever its date.
  final List<Transaction> entries;

  /// Every bank transaction known or fetched for the account.
  final List<BankTransaction> bank;
}

/// App accounts the bank is linked to (those that can be pointed).
final linkedAccountIdsProvider = FutureProvider.autoDispose<List<String>>(
  (ref) => ref.watch(bankSourceProvider).linkedAccountIds(),
);

/// The review of the gap of one account: bank history of the period, pairing
/// and the actions that fix the differences.
final gapReviewProvider = AsyncNotifierProvider.autoDispose
    .family<GapReviewNotifier, GapReviewState, String>(GapReviewNotifier.new);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class GapReviewNotifier extends AsyncNotifier<GapReviewState> {
  GapReviewNotifier(this.accountId);

  final String accountId;

  late DateTime _from;
  late DateTime _today;
  var _tolerance = _defaultToleranceDays;
  var _canGoBack = true;
  var _fetched = <BankTransaction>[];
  var _bankBalance = const Money(0);
  final _rejected = <(String, String)>{};

  @override
  Future<GapReviewState> build() async {
    _today = _day(ref.read(clockProvider).now());
    _from = DateTime(_today.year, _today.month, 1);
    await _fetch();
    return _compute();
  }

  Future<void> _fetch() async {
    final source = ref.read(bankSourceProvider);
    _fetched = await source.fetchTransactions(accountId, _from, _today);
    _bankBalance = await source.fetchBalance(accountId) ?? _bankBalance;
  }

  Future<GapReviewState> _compute() async {
    final sync = ref.read(bankSyncRepositoryProvider);
    final entries = await ref
        .read(transactionRepositoryProvider)
        .watchAll(accountId: accountId)
        .first;
    final byReference = {
      for (final b in await sync.known(accountId)) b.reference: b,
      for (final b in _fetched) b.reference: b,
    };
    final review = pointAccount(
      accountId: accountId,
      entries: entries,
      bank: byReference.values.toList(),
      from: _from,
      today: _today,
      toleranceDays: _tolerance,
      rejected: _rejected,
      rules: await sync.rules(),
    );
    final appBalance = await ref
        .read(accountRepositoryProvider)
        .watchBalance(accountId)
        .first;
    return GapReviewState(
      review: review,
      breakdown: review.breakdown(
        appBalance: appBalance,
        bankBalance: _bankBalance,
      ),
      appBalance: appBalance,
      bankBalance: _bankBalance,
      from: _from,
      toleranceDays: _tolerance,
      canGoBack: _canGoBack,
      ignoredReferences: await sync.ignoredReferences(accountId),
      entries: [
        for (final e in entries)
          if (e.source != TransactionSource.adjustment) e,
      ],
      bank: [
        ...byReference.values,
        // A validated entry before the period: its bank transaction is not
        // fetched, the entry keeps what it said of it.
        for (final e in entries)
          if (e.bankReference case final ref?
              when !byReference.containsKey(ref))
            BankTransaction(
              reference: ref,
              accountId: accountId,
              bookingDate: e.date,
              amount: e.amount,
              rawLabel: e.label,
            ),
      ],
    );
  }

  Future<void> _refresh() async {
    state = AsyncData(await _compute());
  }

  Future<void> setTolerance(int days) async {
    _tolerance = days;
    await _refresh();
  }

  Future<void> goBackOneMonth() async {
    final previous = _from;
    _from = DateTime(_from.year, _from.month - 1, 1);
    state = const AsyncLoading<GapReviewState>();
    state = await AsyncValue.guard(() async {
      await _fetch();
      _canGoBack = _fetched.any((b) => b.bookingDate.isBefore(previous));
      return _compute();
    });
  }

  Future<void> confirm(Transaction entry, BankTransaction bank) =>
      link(entry, bank);

  /// Links every pair still to confirm.
  Future<void> confirmAll() async {
    final pairs = state.value?.review.toConfirm ?? const [];
    await _write(() async {
      for (final pair in pairs) {
        await _link(pair.entry, pair.bank);
      }
    });
  }

  Future<void> reject(Transaction entry, BankTransaction bank) async {
    _rejected.add((entry.id, bank.reference));
    await _refresh();
  }

  Future<void> unlink(Transaction entry, BankTransaction bank) =>
      reject(entry, bank);

  /// Links [entry] to [bank]; the entry takes the amount of the bank. Any link
  /// either of them already had is undone.
  Future<void> link(Transaction entry, BankTransaction bank) async {
    await _write(() async {
      await _undoLinks(entry, bank);
      await _link(entry, bank);
    });
  }

  /// Frees what [entry] and [bank] were linked to, so that no two entries
  /// share a bank reference and the old pairs are not made again.
  Future<void> _undoLinks(Transaction entry, BankTransaction bank) async {
    final repository = ref.read(transactionRepositoryProvider);
    for (final other in await repository.watchAll(accountId: accountId).first) {
      if (other.id == entry.id || other.bankReference != bank.reference) {
        continue;
      }
      await repository.update(
        Transaction(
          id: other.id,
          accountId: other.accountId,
          date: other.date,
          amount: other.amount,
          categoryId: other.categoryId,
          label: other.label,
          source: TransactionSource.manual,
          transferId: other.transferId,
          scheduledPaymentId: other.scheduledPaymentId,
        ),
      );
      _rejected.add((other.id, bank.reference));
    }
    final oldReference = entry.bankReference;
    if (oldReference != null && oldReference != bank.reference) {
      _rejected.add((entry.id, oldReference));
    }
    final review = state.value?.review;
    for (final pair in [...?review?.pointed, ...?review?.toConfirm]) {
      if ((pair.entry.id == entry.id) !=
          (pair.bank.reference == bank.reference)) {
        _rejected.add((pair.entry.id, pair.bank.reference));
      }
    }
  }

  Future<void> addFromBank(BankTransaction bank, String categoryId) async {
    await _write(() async {
      await ref
          .read(transactionRepositoryProvider)
          .add(entryFromBank(bank, categoryId: categoryId));
      final sync = ref.read(bankSyncRepositoryProvider);
      await sync.importNew([bank]);
      await sync.settle(bank);
      await _closeOpenItems(bank, ReconciliationDecision.add);
    });
  }

  /// Moves [entry] to [targetAccountId]; refused when it is a transfer leg
  /// and the other leg is on that account.
  Future<void> moveToAccount(Transaction entry, String targetAccountId) async {
    final entries = ref.read(transactionRepositoryProvider);
    final transferId = entry.transferId;
    if (transferId != null) {
      final legs = await entries.getByTransferId(transferId);
      if (legs.any((l) => l.id != entry.id && l.accountId == targetAccountId)) {
        throw TransferLegConflict(entry.id);
      }
    }
    await _write(
      () => entries.update(
        Transaction(
          id: entry.id,
          accountId: targetAccountId,
          date: entry.date,
          amount: entry.amount,
          categoryId: entry.categoryId,
          label: entry.label,
          source: entry.source,
          transferId: entry.transferId,
          scheduledPaymentId: entry.scheduledPaymentId,
          bankReference: entry.bankReference,
        ),
      ),
    );
  }

  Future<void> delete(Transaction entry) =>
      _write(() => ref.read(transactionRepositoryProvider).delete(entry.id));

  /// Links the pointed pairs and closes the balance gap item of the account.
  Future<void> finish() async {
    final current = await future;
    final item = BalanceGapItem(
      accountId: accountId,
      bankBalance: current.bankBalance,
      appBalance: current.appBalance,
    );
    await _write(() async {
      for (final pair in current.review.pointed) {
        await _link(pair.entry, pair.bank);
      }
      await ref
          .read(bankSyncRepositoryProvider)
          .closeItem(item, ReconciliationDecision.explained.name);
    });
    ref
        .read(resolvedItemsProvider.notifier)
        .add(
          ResolvedItem(
            item,
            ReconciliationDecision.explained,
            pendingCount: current.review.pendingAtBank.length,
          ),
        );
  }

  /// Creates the operation of today that cancels [amount], the part of the
  /// gap that lies before the period.
  Future<void> adjust(Money amount, String categoryId, String label) => _write(
    () => ref
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: const Uuid().v4(),
            accountId: accountId,
            date: _today,
            amount: amount,
            categoryId: categoryId,
            label: label,
            source: TransactionSource.adjustment,
          ),
        ),
  );

  Future<void> _link(Transaction entry, BankTransaction bank) async {
    await ref.read(bankSyncRepositoryProvider).importNew([bank]);
    await matchEntryToBank(ref, entry, bank, takeAmount: true);
    await _closeOpenItems(bank, ReconciliationDecision.link);
  }

  Future<void> _write(Future<void> Function() action) async {
    await ref.read(transactionRepositoryProvider).inTransaction(action);
    ref.invalidate(openItemsProvider);
    await _refresh();
  }

  /// Closes the open items aiming at [bank].
  Future<void> _closeOpenItems(
    BankTransaction bank,
    ReconciliationDecision decision,
  ) async {
    final sync = ref.read(bankSyncRepositoryProvider);
    for (final item in await sync.watchOpenItems().first) {
      final aimsAtBank = switch (item) {
        NewTransactionItem(bank: final b) ||
        AmountMismatchItem(bank: final b) ||
        LabelToLinkItem(bank: final b) => b.reference == bank.reference,
        _ => false,
      };
      if (aimsAtBank) await sync.closeItem(item, decision.name);
    }
  }
}
