import 'dart:math' as math;

import '../model/transaction.dart';
import '../model/transaction_source.dart';
import '../money.dart';
import '../operations/operations_list.dart' show normalizeSearch;

const _maxSuggestions = 4;
const _maxAgeDays = 730;
const _halfLifeDays = 180;

String _collapse(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

int _dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

class _Group {
  _Group(this.display, this.latest);

  String display;
  DateTime latest;
  double score = 0;
}

/// Labels to suggest for an entry in [categoryId] made on [date]: the labels
/// of past entries of that category, ranked by recency, closeness of the
/// amount, same weekday and same month, filtered by [text]. At most 4.
/// [amount] is taken in absolute value; [editingId] is left out of the
/// history.
List<String> suggestLabels({
  required List<Transaction> history,
  required String categoryId,
  required String categoryName,
  Money? amount,
  required DateTime date,
  String text = '',
  String? editingId,
}) {
  final today = DateTime(date.year, date.month, date.day);
  final todayNumber = _dayNumber(today);
  final categoryKey = _collapse(categoryName).toLowerCase();
  final wanted = amount?.cents.abs();
  final groups = <String, _Group>{};
  for (final t in history) {
    if (t.categoryId != categoryId ||
        t.transferId != null ||
        t.source == TransactionSource.bank ||
        t.id == editingId) {
      continue;
    }
    final age = todayNumber - _dayNumber(t.date);
    if (age < 0 || age > _maxAgeDays) continue;
    final shown = _collapse(t.label);
    final key = shown.toLowerCase();
    if (key.isEmpty || key == categoryKey) continue;
    final actual = t.amount.cents.abs();
    final magnitude = wanted == null || wanted == 0
        ? 1.0
        : math.max(actual, wanted) == 0
        ? 1.0
        : math.min(actual, wanted) / math.max(actual, wanted);
    final weight =
        math.pow(0.5, age / _halfLifeDays) *
        magnitude *
        (t.date.weekday == today.weekday ? 2 : 1) *
        (t.date.month == today.month ? 2 : 1);
    final day = DateTime(t.date.year, t.date.month, t.date.day);
    final group = groups.putIfAbsent(key, () => _Group(shown, day));
    if (day.isAfter(group.latest)) {
      group.latest = day;
      group.display = shown;
    }
    group.score += weight;
  }
  final ranked = groups.entries.toList()
    ..sort((a, b) {
      final byScore = b.value.score.compareTo(a.value.score);
      if (byScore != 0) return byScore;
      final byDate = b.value.latest.compareTo(a.value.latest);
      if (byDate != 0) return byDate;
      return a.value.display.toLowerCase().compareTo(
        b.value.display.toLowerCase(),
      );
    });
  final query = normalizeSearch(_collapse(text));
  final equalsOne =
      query.isNotEmpty &&
      ranked.any((e) => normalizeSearch(e.value.display) == query);
  return [
    for (final e in ranked)
      if (query.isEmpty ||
          equalsOne ||
          normalizeSearch(e.value.display).contains(query))
        e.value.display,
  ].take(_maxSuggestions).toList();
}

/// Longest label the entry field accepts.
const maxLabelLength = 60;

/// The label to store for what was typed: trimmed, inner blanks collapsed;
/// [fallback] (category name, transfer label) when nothing is left.
String resolveLabel(String typed, {required String fallback}) {
  final label = _collapse(typed);
  return label.isEmpty ? fallback : label;
}
