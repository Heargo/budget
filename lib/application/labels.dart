import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/labels/label_suggestions.dart';
import '../domain/money.dart';
import 'entry.dart';

/// What the suggestions depend on.
typedef LabelQuery = ({
  String categoryId,
  String categoryName,
  int? cents,
  DateTime date,
  String text,
  String? editingId,
});

/// Suggested labels for an entry, from the existing operations.
final labelSuggestionsProvider = Provider.autoDispose
    .family<List<String>, LabelQuery>((ref, q) {
      final history = ref.watch(transactionsProvider).value;
      if (history == null) return const [];
      return suggestLabels(
        history: history,
        categoryId: q.categoryId,
        categoryName: q.categoryName,
        amount: q.cents == null ? null : Money(q.cents!),
        date: q.date,
        text: q.text,
        editingId: q.editingId,
      );
    });
