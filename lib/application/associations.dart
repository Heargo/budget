import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/reconciliation/associations.dart';
import 'bank_links.dart';
import 'sync.dart';

export '../domain/reconciliation/associations.dart';

/// The bank history for a filter: grouped by day, with the counters. Reads
/// the stored transactions only: it never asks the bank.
final associationsProvider =
    FutureProvider.family<AssociationsView, AssociationsFilter>((
      ref,
      filter,
    ) async {
      final (history, lastSync) = await (
        ref.watch(bankHistoryProvider.future),
        ref.watch(lastSyncProvider.future),
      ).wait;
      return buildAssociations(
        history: history,
        filter: filter,
        lastSync: lastSync,
      );
    });
