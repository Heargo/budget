import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/reconciliation/bank_status.dart';
import '../../../domain/reconciliation/reconciliation.dart';

/// What "Lier automatiquement" can do for a bank transaction.
enum AutoLinkKind { candidate, none, alreadyLinked }

class AutoLink {
  const AutoLink(this.kind, {this.candidate, this.linkedElsewhere = false});

  final AutoLinkKind kind;

  /// The entry that would be linked; null when [kind] is none.
  final Transaction? candidate;

  /// The candidate carries another bank transaction, which would be undone.
  final bool linkedElsewhere;
}

/// The automatic link of [bank] among [entries].
AutoLink autoLink(BankTransaction bank, Iterable<Transaction> entries) {
  final best = bestMatch(bank, entries);
  if (best == null) return const AutoLink(AutoLinkKind.none);
  if (best.bankReference == bank.reference) {
    return AutoLink(AutoLinkKind.alreadyLinked, candidate: best);
  }
  return AutoLink(
    AutoLinkKind.candidate,
    candidate: best,
    linkedElsewhere: best.bankReference != null,
  );
}

/// Days from [bankDate] to [entryDate] (negative when the entry is earlier).
int dayShift(DateTime entryDate, DateTime bankDate) =>
    daysBetween(entryDate, bankDate);

enum CategoryOrigin { rule, fallback }

class ProposedCategory {
  const ProposedCategory(this.category, this.origin, {this.pattern});

  final Category? category;
  final CategoryOrigin origin;

  /// The learned pattern when [origin] is rule.
  final String? pattern;
}

/// The category an operation added from [bank] is filed under, and why.
ProposedCategory proposedCategoryFor(
  BankTransaction bank,
  List<LearnedRule> rules,
  List<Category> categories,
) {
  final category = proposedCategory(bank, rules, categories);
  final normalized = normalizeLabel(bank.rawLabel);
  LearnedRule? rule;
  for (final r in rules) {
    if (r.matches(bank.rawLabel)) {
      rule = r;
      break;
    }
  }
  if (rule == null) {
    for (final r in rules) {
      if (r.matches(normalized)) {
        rule = r;
        break;
      }
    }
  }
  if (rule != null && category?.id == rule.categoryId) {
    return ProposedCategory(
      category,
      CategoryOrigin.rule,
      pattern: rule.pattern,
    );
  }
  return ProposedCategory(category, CategoryOrigin.fallback);
}

class PickRow {
  const PickRow({
    required this.entry,
    required this.sameAmount,
    required this.linkedBankLabel,
    required this.linkedHere,
  });

  final Transaction entry;
  final bool sameAmount;

  /// Raw label of the other bank transaction the entry carries.
  final String? linkedBankLabel;

  /// The entry carries the bank transaction being associated.
  final bool linkedHere;

  bool get linked => entry.bankReference != null;
}

class PickDay {
  const PickDay({required this.day, required this.rows});

  final DateTime day;
  final List<PickRow> rows;
}

class PickList {
  const PickList({required this.days, required this.nearestDay});

  /// Newest day first.
  final List<PickDay> days;

  /// The day closest to the bank date; null when there is none.
  final DateTime? nearestDay;
}

/// Every entry of [entries], grouped by day, for associating [bank].
PickList buildPickList({
  required BankTransaction bank,
  required Iterable<Transaction> entries,
  required Iterable<BankTransaction> bankTransactions,
}) {
  final labels = {for (final b in bankTransactions) b.reference: b.rawLabel};
  final byDay = <DateTime, List<PickRow>>{};
  for (final e in entries) {
    final here = e.bankReference == bank.reference;
    byDay
        .putIfAbsent(DateTime(e.date.year, e.date.month, e.date.day), () => [])
        .add(
          PickRow(
            entry: e,
            sameAmount: e.amount == bank.amount,
            linkedBankLabel: here || e.bankReference == null
                ? null
                : labels[e.bankReference],
            linkedHere: here,
          ),
        );
  }
  final days = [
    for (final e in byDay.entries) PickDay(day: e.key, rows: e.value),
  ]..sort((a, b) => b.day.compareTo(a.day));
  DateTime? nearest;
  var gap = 0;
  for (final d in days) {
    final g = daysBetween(d.day, bank.bookingDate).abs();
    if (nearest == null || g < gap) {
      nearest = d.day;
      gap = g;
    }
  }
  return PickList(days: days, nearestDay: nearest);
}
