import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/operations/operations_list.dart';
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
