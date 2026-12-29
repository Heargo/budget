import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/account_repository.dart';
import '../domain/budget_error.dart';
import '../domain/clock.dart';
import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/reconciliation.dart';
import '../domain/recurrence/recurrence.dart';
import '../domain/scheduled_payment_repository.dart';
import '../domain/transaction_repository.dart';
import 'joint_people.dart';
import 'providers.dart';

const _uuid = Uuid();

/// All accounts, in repository order.
final accountsProvider = StreamProvider.autoDispose<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// All categories, archived ones included.
final categoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

/// Every transaction, newest first.
final transactionsProvider = StreamProvider.autoDispose<List<Transaction>>(
  (ref) => ref.watch(transactionRepositoryProvider).watchAll(),
);

/// Every scheduled payment.
final scheduledPaymentsProvider =
    StreamProvider.autoDispose<List<ScheduledPayment>>(
      (ref) => ref.watch(scheduledPaymentRepositoryProvider).watchAll(),
    );

/// The value of a watched stream provider when it already has one, else the
/// first value of [fallback]. Providers that `ref.watch` the stream provider
/// follow its updates; the fallback covers readers that nobody listens to,
/// where the stream provider does not emit.
Future<T> valueOrFirst<T>(
  AsyncValue<T> watched,
  Stream<T> Function() fallback,
) {
  final value = watched.value;
  return value != null ? Future.value(value) : fallback().first;
}

/// Current balance of one account.
final accountBalanceProvider = StreamProvider.autoDispose.family<Money, String>(
  (ref, accountId) =>
      ref.watch(accountRepositoryProvider).watchBalance(accountId),
);

DateTime _today(Clock clock) {
  final now = clock.now();
  return DateTime(now.year, now.month, now.day);
}

/// Records a manual expense (negative [amount]) or income (positive).
Future<void> addTransaction({
  required TransactionRepository repository,
  required Clock clock,
  required String accountId,
  required Money amount,
  required String label,
  String? categoryId,
  DateTime? date,
  String? personId,
  AccountRepository? accounts,
}) => writeNamingPerson(
  accounts,
  personId,
  [accountId],
  () => repository.add(
    Transaction(
      id: _uuid.v4(),
      accountId: accountId,
      date: date ?? _today(clock),
      amount: amount,
      categoryId: categoryId,
      label: label,
      source: TransactionSource.manual,
      personId: personId,
    ),
  ),
);

/// Records a transfer of [amount] (positive) between two accounts.
Future<void> addTransfer({
  required TransactionRepository repository,
  required Clock clock,
  required String fromAccountId,
  required String toAccountId,
  required Money amount,
  required String label,
  DateTime? date,
  String? personId,
  AccountRepository? accounts,
}) => writeNamingPerson(
  accounts,
  personId,
  [fromAccountId, toAccountId],
  () => repository.addTransfer(
    transferId: _uuid.v4(),
    fromTransactionId: _uuid.v4(),
    toTransactionId: _uuid.v4(),
    fromAccountId: fromAccountId,
    toAccountId: toAccountId,
    amount: amount,
    date: date ?? _today(clock),
    label: label,
    personId: personId,
  ),
);

/// Replaces the transaction having [transaction]'s id. The amount of a
/// `bank` or `matched` entry is fixed by the bank ([FixedByBank]). On a
/// transfer, the other movement follows (opposite amount, same date, label).
/// [overrideBank] lets the user change it anyway. A transfer whose other
/// account is on the other phone keeps its amount and date ([LockedTransfer])
/// unless [overrideShared], for an account no longer shared.
Future<void> updateTransaction({
  required TransactionRepository repository,
  required Transaction transaction,
  bool overrideBank = false,
  bool overrideShared = false,
  AccountRepository? accounts,
}) => repository.inTransaction(() async {
  final existing = await repository.getById(transaction.id);
  if (existing == null) throw TransactionNotFound(transaction.id);
  if (!overrideBank &&
      existing.source != TransactionSource.manual &&
      existing.source != TransactionSource.imported &&
      existing.amount != transaction.amount) {
    throw FixedByBank(existing.id);
  }
  final transferId = existing.transferId;
  final movements = transferId == null
      ? const <Transaction>[]
      : await repository.getByTransferId(transferId);
  // A lone movement: the other account is on the other phone.
  if (!overrideShared &&
      movements.length == 1 &&
      (existing.amount != transaction.amount ||
          existing.date != transaction.date)) {
    throw LockedTransfer(existing.id);
  }
  await writeNamingPerson(accounts, transaction.personId, [
    transaction.accountId,
    for (final m in movements) m.accountId,
  ], () => repository.update(transaction));
  for (final other in movements) {
    if (other.id == transaction.id) continue;
    await repository.update(
      Transaction(
        id: other.id,
        accountId: other.accountId,
        date: transaction.date,
        amount: -transaction.amount,
        categoryId: other.categoryId,
        label: transaction.label,
        source: other.source,
        transferId: other.transferId,
        scheduledPaymentId: other.scheduledPaymentId,
        bankReference: other.bankReference,
        personId: transaction.personId,
      ),
    );
  }
});

/// Deletes the transaction [id]; a transfer loses both movements. One whose
/// other account is on the other phone is kept ([LockedTransfer]) unless
/// [overrideShared].
Future<void> deleteTransaction({
  required TransactionRepository repository,
  required String id,
  bool overrideShared = false,
}) => repository.inTransaction(() async {
  final existing = await repository.getById(id);
  if (existing == null) return;
  final transferId = existing.transferId;
  if (transferId == null) {
    await repository.delete(id);
    return;
  }
  final movements = await repository.getByTransferId(transferId);
  if (movements.length == 1 && !overrideShared) throw LockedTransfer(id);
  for (final movement in movements) {
    await repository.delete(movement.id);
  }
});

/// Programs the repetition of an entry made today: a scheduled payment whose
/// [recurrence] starts today (that occurrence is today's entry, already
/// materialized). [amount] is signed; [toAccountId] makes it a transfer.
/// Does nothing when no occurrence remains.
Future<void> scheduleRepeat({
  required ScheduledPaymentRepository repository,
  required Recurrence recurrence,
  required String accountId,
  required Money amount,
  required String label,
  String? categoryId,
  String? toAccountId,
  String? personId,
  AccountRepository? accounts,
}) async {
  if (recurrence.occurrence(1) == null) return;
  final payment = ScheduledPayment(
    id: _uuid.v4(),
    accountId: accountId,
    amount: amount,
    categoryId: categoryId,
    label: label,
    kind: toAccountId != null
        ? ScheduledPaymentKind.transfer
        : amount.cents < 0
        ? ScheduledPaymentKind.bill
        : ScheduledPaymentKind.income,
    recurrence: recurrence,
    toAccountId: toAccountId,
    materializedThrough: recurrence.start,
    personId: personId,
  );
  await writeNamingPerson(accounts, personId, [
    accountId,
    toAccountId,
  ], () => repository.upsert(payment));
}

/// Programs an entry dated in the future as a scheduled payment: one
/// occurrence on [date] without [recurrence], else the repetition, which
/// starts at [date]. Nothing is materialized until the day comes.
Future<void> scheduleEntry({
  required ScheduledPaymentRepository repository,
  required DateTime date,
  Recurrence? recurrence,
  required String accountId,
  required Money amount,
  required String label,
  String? categoryId,
  String? toAccountId,
  String? personId,
  AccountRepository? accounts,
}) => writeNamingPerson(accounts, personId, [accountId, toAccountId], () {
  final payment = ScheduledPayment(
    id: _uuid.v4(),
    accountId: accountId,
    amount: amount,
    categoryId: categoryId,
    label: label,
    kind: toAccountId != null
        ? ScheduledPaymentKind.transfer
        : amount.cents < 0
        ? ScheduledPaymentKind.bill
        : ScheduledPaymentKind.income,
    recurrence:
        recurrence ??
        Recurrence(
          start: date,
          interval: const Interval(1, IntervalUnit.month),
          end: const RecurrenceEnd.count(1),
        ),
    toAccountId: toAccountId,
    personId: personId,
  );
  return repository.upsert(payment);
});

/// The bank transaction behind an entry, by account and `bankReference`;
/// null when the history no longer has it.
final linkedBankTransactionProvider = FutureProvider.autoDispose
    .family<BankTransaction?, ({String accountId, String reference})>((
      ref,
      key,
    ) async {
      final known = await ref
          .watch(bankSyncRepositoryProvider)
          .known(key.accountId);
      for (final b in known) {
        if (b.reference == key.reference) return b;
      }
      return null;
    });
