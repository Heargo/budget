import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/clock.dart';
import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/transaction_repository.dart';
import 'providers.dart';

const _uuid = Uuid();

// One-shot reads (`first`), not live streams: the entry screen needs a
// snapshot, and a long-lived query subscription would outlive the screen.

/// A snapshot of [stream]'s first value. The subscription is cancelled
/// without waiting: the entry screen needs the current rows, not live updates.
Future<T> _snapshot<T>(Stream<T> stream) {
  final completer = Completer<T>();
  late final StreamSubscription<T> subscription;
  subscription = stream.listen(
    (value) {
      if (completer.isCompleted) return;
      completer.complete(value);
      unawaited(subscription.cancel());
    },
    onError: (Object error, StackTrace stack) {
      if (completer.isCompleted) return;
      completer.completeError(error, stack);
      unawaited(subscription.cancel());
    },
  );
  return completer.future;
}

/// All accounts, in repository order.
final accountsProvider = FutureProvider<List<Account>>(
  (ref) => _snapshot(ref.watch(accountRepositoryProvider).watchAll()),
);

/// All categories, archived ones included.
final categoriesProvider = FutureProvider<List<Category>>(
  (ref) => _snapshot(ref.watch(categoryRepositoryProvider).watchAll()),
);

/// Current balance of one account.
final accountBalanceProvider = FutureProvider.family<Money, String>(
  (ref, accountId) =>
      _snapshot(ref.watch(accountRepositoryProvider).watchBalance(accountId)),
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
}) => repository.add(
  Transaction(
    id: _uuid.v4(),
    accountId: accountId,
    date: _today(clock),
    amount: amount,
    categoryId: categoryId,
    label: label,
    source: TransactionSource.manual,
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
}) => repository.addTransfer(
  transferId: _uuid.v4(),
  fromTransactionId: _uuid.v4(),
  toTransactionId: _uuid.v4(),
  fromAccountId: fromAccountId,
  toAccountId: toAccountId,
  amount: amount,
  date: _today(clock),
  label: label,
);
