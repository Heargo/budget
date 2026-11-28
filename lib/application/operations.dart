import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/forecast/account_filter.dart';
import '../domain/operations/operations_list.dart';
import '../domain/operations/upcoming_count.dart';
import 'entry.dart';
import 'providers.dart';

export '../domain/operations/operations_list.dart';

/// The operations list for a filter: filtered, grouped by day, with totals.
final operationsProvider =
    FutureProvider.family<OperationsView, OperationsFilter>((
      ref,
      filter,
    ) async {
      final transactionsNow = ref.watch(transactionsProvider);
      final categoriesNow = ref.watch(categoriesProvider);
      final (transactions, categories) = await (
        valueOrFirst(
          transactionsNow,
          ref.read(transactionRepositoryProvider).watchAll,
        ),
        valueOrFirst(
          categoriesNow,
          ref.read(categoryRepositoryProvider).watchAll,
        ),
      ).wait;
      return buildOperations(
        transactions: transactions,
        categories: categories,
        filter: filter,
      );
    });

/// How many scheduled payments are still to come for an account filter.
final upcomingOperationsCountProvider = FutureProvider.autoDispose
    .family<int, AccountFilter>((ref, filter) async {
      final payments = await valueOrFirst(
        ref.watch(scheduledPaymentsProvider),
        ref.read(scheduledPaymentRepositoryProvider).watchAll,
      );
      final now = ref.read(clockProvider).now();
      return upcomingOperationsCount(
        payments: payments,
        filter: filter,
        today: DateTime(now.year, now.month, now.day),
      );
    });
