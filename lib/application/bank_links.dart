import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/budget_error.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/associations.dart';
import '../domain/reconciliation/bank_status.dart';
import '../domain/reconciliation/reconciliation.dart';
import 'providers.dart';
import 'sharing.dart';

export '../domain/reconciliation/associations.dart'
    show BankHistoryItem, BankPeriodSelection, selectBankPeriod;
export '../domain/reconciliation/bank_status.dart' show BankStatus;

const _uuid = Uuid();

/// Puts everything back as it was before an action.
typedef Undo = Future<void> Function();

final _storedBankProvider = StreamProvider<List<BankTransaction>>(
  (ref) => ref.watch(bankSyncRepositoryProvider).watchAll(),
);

final _storedEntriesProvider = StreamProvider<List<Transaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchAll(),
);

/// The bank transactions stored locally (every account and status), newest
/// first. Never asks the bank: it only changes when a sync stores new lines.
final bankHistoryProvider = StreamProvider<List<BankHistoryItem>>((ref) async* {
  final bank = await ref.watch(_storedBankProvider.future);
  final entries = await ref.watch(_storedEntriesProvider.future);
  final carrier = {
    for (final e in entries)
      if (e.bankReference != null) e.bankReference!: e,
  };
  yield [
    for (final b in bank) BankHistoryItem(bank: b, entry: carrier[b.reference]),
  ];
});

/// The bank status of an entry and, once linked, the raw label of its bank
/// transaction.
typedef BankStatusInfo = ({BankStatus status, String? bankLabel});

/// Looks up the bank status of an entry; null when it has none. An account
/// with no stored bank transaction is not linked. The coverage, shared by the
/// whole connection, starts at the oldest stored bank transaction.
final bankStatusLookupProvider =
    Provider<BankStatusInfo? Function(Transaction)>((ref) {
      final history = ref.watch(bankHistoryProvider).value ?? const [];
      final now = ref.watch(clockProvider).now();
      final today = DateTime(now.year, now.month, now.day);
      DateTime? coverage;
      final linkedAccounts = <String>{};
      final labels = <String, String>{};
      for (final item in history) {
        final b = item.bank;
        labels['${b.accountId}/${b.reference}'] = b.rawLabel;
        linkedAccounts.add(b.accountId);
        if (coverage == null || b.bookingDate.isBefore(coverage)) {
          coverage = b.bookingDate;
        }
      }
      return (entry) {
        final status = bankStatus(
          entry,
          accountLinked: linkedAccounts.contains(entry.accountId),
          coverageStart: coverage,
          today: today,
        );
        if (status == null) return null;
        return (
          status: status,
          bankLabel: labels['${entry.accountId}/${entry.bankReference}'],
        );
      };
    });

Transaction _with(
  Transaction t, {
  TransactionSource? source,
  Object? bankReference = _keep,
  Money? amount,
}) => Transaction(
  id: t.id,
  accountId: t.accountId,
  date: t.date,
  amount: amount ?? t.amount,
  categoryId: t.categoryId,
  label: t.label,
  source: source ?? t.source,
  transferId: t.transferId,
  scheduledPaymentId: t.scheduledPaymentId,
  bankReference: identical(bankReference, _keep)
      ? t.bankReference
      : bankReference as String?,
  personId: t.personId,
);

const _keep = Object();

/// The source of an entry once it loses its bank transaction.
TransactionSource _released(TransactionSource s) =>
    s == TransactionSource.matched ? TransactionSource.manual : s;

/// What an action changed, to put it back.
class _Backup {
  final entries = <Transaction>[];
  final deleted = <String>[];
  final bank = <(BankTransaction, bool)>[];
  final removed = <BankTransaction>[];
}

Undo _undoer(Ref ref, _Backup backup) => () async {
  final entries = ref.read(transactionRepositoryProvider);
  final sync = ref.read(bankSyncRepositoryProvider);
  await entries.inTransaction(() async {
    await sync.importNew(backup.removed);
    for (final id in backup.deleted) {
      await entries.delete(id);
    }
    for (final e in backup.entries) {
      await entries.update(e);
    }
    for (final (bank, settled) in backup.bank) {
      await (settled ? sync.settle(bank) : sync.reopen(bank));
    }
  });
};

Future<List<Transaction>> _carriers(Ref ref, String bankReference) async => [
  for (final t
      in await ref.read(transactionRepositoryProvider).watchAll().first)
    if (t.bankReference == bankReference) t,
];

/// Links the bank transaction [bankReference] to the operation [entryId].
/// With [allowMismatch] the entry keeps its own amount when they differ. The
/// amount of a transfer whose other account is on the other phone is not
/// corrected while the account is shared ([LockedTransfer]).
Future<Undo> linkBankTransaction(
  Ref ref,
  String bankReference,
  String entryId, {
  bool correctAmount = false,
  bool allowMismatch = false,
}) async {
  final entries = ref.read(transactionRepositoryProvider);
  final sync = ref.read(bankSyncRepositoryProvider);
  final backup = _Backup();
  await entries.inTransaction(() async {
    final bank = await sync.find(bankReference);
    if (bank == null) throw TransactionNotFound(bankReference);
    final entry = await entries.getById(entryId);
    if (entry == null) throw TransactionNotFound(entryId);
    if (!correctAmount && !allowMismatch && entry.amount != bank.amount) {
      throw AmountMismatch(bankReference);
    }
    final transferId = entry.transferId;
    if (correctAmount &&
        entry.amount != bank.amount &&
        transferId != null &&
        (await entries.getByTransferId(transferId)).length == 1 &&
        await ref.read(sharingProvider).sharedAccountId() == entry.accountId) {
      throw LockedTransfer(entry.id);
    }
    // Its previous bank transaction, if any, is left behind.
    final previous = entry.bankReference == null
        ? null
        : await sync.find(entry.bankReference!, accountId: entry.accountId);
    backup.bank.add((bank, await sync.isSettled(bank)));
    if (previous != null && previous.reference != bank.reference) {
      backup.bank.add((previous, await sync.isSettled(previous)));
    }
    for (final other in await _carriers(ref, bankReference)) {
      if (other.id == entry.id) continue;
      backup.entries.add(other);
      await entries.update(
        _with(other, source: _released(other.source), bankReference: null),
      );
    }
    backup.entries.add(entry);
    await entries.update(
      _with(
        entry,
        source: entry.source == TransactionSource.bank
            ? TransactionSource.bank
            : TransactionSource.matched,
        bankReference: bank.reference,
        amount: correctAmount ? bank.amount : null,
      ),
    );
    if (previous != null && previous.reference != bank.reference) {
      await sync.reopen(previous);
    }
    await sync.settle(bank);
  });
  return _undoer(ref, backup);
}

/// Links a bank transaction to an operation: `(bankRef, entryId)`. Throws
/// [AmountMismatch] when the amounts differ unless `correctAmount`, which
/// gives the operation the amount of the bank. Returns the undo.
final linkBankTransactionProvider =
    Provider<
      Future<Undo> Function(
        String bankReference,
        String entryId, {
        bool correctAmount,
      })
    >(
      (ref) =>
          (bankReference, entryId, {correctAmount = false}) =>
              linkBankTransaction(
                ref,
                bankReference,
                entryId,
                correctAmount: correctAmount,
              ),
    );

/// Detaches the operation from the bank transaction `bankRef`, which goes
/// back to pending. Returns the undo.
final unlinkBankTransactionProvider = Provider<Future<Undo> Function(String)>(
  (ref) => (bankReference) async {
    final entries = ref.read(transactionRepositoryProvider);
    final sync = ref.read(bankSyncRepositoryProvider);
    final backup = _Backup();
    await entries.inTransaction(() async {
      for (final e in await _carriers(ref, bankReference)) {
        backup.entries.add(e);
        await entries.update(
          _with(e, source: _released(e.source), bankReference: null),
        );
      }
      final bank = await sync.find(bankReference);
      if (bank != null) {
        backup.bank.add((bank, await sync.isSettled(bank)));
        await sync.reopen(bank);
      }
    });
    return _undoer(ref, backup);
  },
);

/// Adds the bank transaction `bankRef` as a new operation of source bank,
/// linked, filed by the learned rules or else under Divers / Autre revenu.
/// Throws [BankAlreadyLinked] when it already carries one. Returns the undo.
final addFromBankProvider = Provider<Future<Undo> Function(String)>(
  (ref) => (bankReference) async {
    final entries = ref.read(transactionRepositoryProvider);
    final sync = ref.read(bankSyncRepositoryProvider);
    final backup = _Backup();
    await entries.inTransaction(() async {
      final bank = await sync.find(bankReference);
      if (bank == null) throw TransactionNotFound(bankReference);
      if ((await _carriers(ref, bankReference)).isNotEmpty) {
        throw BankAlreadyLinked(bankReference);
      }
      final categories = await ref
          .read(categoryRepositoryProvider)
          .watchAll()
          .first;
      final id = _uuid.v4();
      backup.deleted.add(id);
      backup.bank.add((bank, await sync.isSettled(bank)));
      await entries.add(
        Transaction(
          id: id,
          accountId: bank.accountId,
          date: DateTime(
            bank.bookingDate.year,
            bank.bookingDate.month,
            bank.bookingDate.day,
          ),
          amount: bank.amount,
          categoryId: proposedCategory(
            bank,
            await sync.rules(),
            categories,
          )?.id,
          label: normalizeLabel(bank.rawLabel),
          source: TransactionSource.bank,
          bankReference: bank.reference,
        ),
      );
      await sync.settle(bank);
    });
    return _undoer(ref, backup);
  },
);

/// Removes the bank transactions [references] from the local history. The
/// operations carrying them are kept and unlinked. Returns the undo.
final deleteBankTransactionsProvider =
    Provider<Future<Undo> Function(List<String>)>(
      (ref) => (references) async {
        final entries = ref.read(transactionRepositoryProvider);
        final sync = ref.read(bankSyncRepositoryProvider);
        final backup = _Backup();
        await entries.inTransaction(() async {
          final stored = await entries.watchAll().first;
          for (final reference in references) {
            for (final e in stored.where((t) => t.bankReference == reference)) {
              backup.entries.add(e);
              await entries.update(
                _with(e, source: _released(e.source), bankReference: null),
              );
            }
            final bank = await sync.find(reference);
            if (bank == null) continue;
            backup.removed.add(bank);
            backup.bank.add((bank, await sync.isSettled(bank)));
          }
          await sync.delete(backup.removed);
        });
        return _undoer(ref, backup);
      },
    );
