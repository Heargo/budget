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

/// All accounts, in repository order.
final accountsProvider = StreamProvider.autoDispose<List<Account>>(
  (ref) => ref.watch(accountRepositoryProvider).watchAll(),
);

/// All categories, archived ones included.
final categoriesProvider = StreamProvider.autoDispose<List<Category>>(
  (ref) => ref.watch(categoryRepositoryProvider).watchAll(),
);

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
