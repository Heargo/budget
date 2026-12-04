import '../../../application/gap_review.dart';
import '../../../domain/dashboard/period.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/reconciliation/gap_review.dart';
import '../../../domain/reconciliation/reconciliation.dart';
import '../../../l10n/app_localizations.dart';

enum GapFilter { todo, pending, done }

enum GapLineKind { toConfirm, pointed, confirmed, missing, absent, pending }

/// One card of the list: a pair, or a lone bank transaction or entry.
class GapLine {
  const GapLine({
    required this.kind,
    required this.key,
    required this.day,
    this.entry,
    this.bank,
    this.offsetDays = 0,
    this.nearestEntryDays,
  });

  final GapLineKind kind;

  /// Bank reference for a pair or a bank line, entry id otherwise.
  final String key;
  final DateTime day;
  final Transaction? entry;
  final BankTransaction? bank;
  final int offsetDays;
  final int? nearestEntryDays;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

List<GapLine> _pairs(List<GapPair> pairs, GapLineKind kind) => [
  for (final p in pairs)
    GapLine(
      kind: kind,
      key: p.bank.reference,
      day: _day(p.bank.bookingDate),
      entry: p.entry,
      bank: p.bank,
      offsetDays: p.offsetDays,
    ),
];

List<GapLine> _entries(List<Transaction> entries, GapLineKind kind) => [
  for (final e in entries)
    GapLine(kind: kind, key: e.id, day: _day(e.date), entry: e),
];

/// How many lines each filter holds.
int gapCount(GapReview review, GapFilter filter) => switch (filter) {
  GapFilter.todo =>
    review.toConfirm.length +
        review.missingInApp.length +
        review.absentFromBank.length,
  GapFilter.pending => review.pendingAtBank.length,
  GapFilter.done => review.confirmed.length + review.pointed.length,
};

/// The lines of [filter], most recent day first.
List<GapLine> gapLines(GapReviewState state, GapFilter filter) {
  final review = state.review;
  final lines = switch (filter) {
    GapFilter.todo => [
      ..._pairs(review.toConfirm, GapLineKind.toConfirm),
      for (final m in review.missingInApp)
        GapLine(
          kind: GapLineKind.missing,
          key: m.bank.reference,
          day: _day(m.bank.bookingDate),
          bank: m.bank,
          nearestEntryDays: m.nearestEntryDays,
        ),
      ..._entries(review.absentFromBank, GapLineKind.absent),
    ],
    GapFilter.pending => _entries(review.pendingAtBank, GapLineKind.pending),
    GapFilter.done => [
      ..._pairs(review.pointed, GapLineKind.pointed),
      ..._pairs(review.confirmed, GapLineKind.confirmed),
    ],
  };
  return lines..sort((a, b) => b.day.compareTo(a.day));
}

/// The category proposed to file [bank] under: the learned one, else the
/// miscellaneous one, else the first of its type.
Category? proposedCategory(
  BankTransaction bank,
  List<LearnedRule> rules,
  List<Category> categories,
) {
  final type = bank.amount.cents < 0
      ? CategoryType.expense
      : CategoryType.income;
  final usable = categories
      .where((c) => c.type == type && !c.archived)
      .toList();
  final learned = learnedCategoryFor(bank, rules);
  for (final c in usable) {
    if (c.id == learned) return c;
  }
  const misc = {'DIVERS', 'OTHER', 'MISC', 'AUTRE REVENU', 'OTHER INCOME'};
  for (final c in usable) {
    if (misc.contains(foldName(c.name))) return c;
  }
  return usable.firstOrNull;
}

/// A bank transaction name for a sentence: `CB BOULANGERIE MARIE 12/11` reads
/// `Boulangerie Marie`.
String bankDisplayName(String rawLabel) {
  final name = normalizeLabel(rawLabel);
  if (name.isEmpty) return rawLabel;
  return name
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0] + w.substring(1).toLowerCase())
      .join(' ');
}

/// Every operation of the account on the other side of [picked], closest
/// amount first, then free lines before linked ones, then closest date.
List<GapLine> pickCandidates(GapReviewState state, GapLine picked) {
  final review = state.review;
  final pairs = <GapPair, GapLineKind>{
    for (final p in review.toConfirm) p: GapLineKind.toConfirm,
    for (final p in review.pointed) p: GapLineKind.pointed,
    for (final p in review.confirmed) p: GapLineKind.confirmed,
  };
  final ownReference = picked.entry?.bankReference;
  final ownEntryId = picked.entry?.id;
  final lines = <GapLine>[];

  if (picked.bank != null) {
    final pending = {for (final e in review.pendingAtBank) e.id};
    for (final e in state.entries) {
      final pair = pairs.entries
          .where((p) => p.key.entry.id == e.id)
          .firstOrNull;
      final ref = e.bankReference;
      final bank = pair?.key.bank ?? _bankOf(state, ref);
      lines.add(
        GapLine(
          kind:
              pair?.value ??
              (bank != null
                  ? GapLineKind.confirmed
                  : pending.contains(e.id)
                  ? GapLineKind.pending
                  : GapLineKind.absent),
          key: e.id,
          day: _day(e.date),
          entry: e,
          bank: bank,
        ),
      );
    }
  } else {
    for (final b in state.bank) {
      if (b.reference == ownReference) continue;
      final pair = pairs.entries
          .where((p) => p.key.bank.reference == b.reference)
          .firstOrNull;
      if (pair != null && pair.key.entry.id == ownEntryId) continue;
      final entry =
          pair?.key.entry ??
          state.entries
              .where((e) => e.bankReference == b.reference)
              .firstOrNull;
      lines.add(
        GapLine(
          kind:
              pair?.value ??
              (entry != null ? GapLineKind.confirmed : GapLineKind.missing),
          key: b.reference,
          day: _day(b.bookingDate),
          entry: entry,
          bank: b,
        ),
      );
    }
  }
  final keyed =
      [
        for (final l in lines)
          (
            l,
            pickGap(picked, l),
            l.entry != null && l.bank != null,
            pickDays(picked, l),
          ),
      ]..sort((a, b) {
        final byAmount = a.$2.compareTo(b.$2);
        if (byAmount != 0) return byAmount;
        if (a.$3 != b.$3) return a.$3 ? 1 : -1;
        return a.$4.compareTo(b.$4);
      });
  return [for (final k in keyed) k.$1];
}

BankTransaction? _bankOf(GapReviewState state, String? reference) =>
    reference == null
    ? null
    : state.bank.where((b) => b.reference == reference).firstOrNull;

/// What sets a candidate apart in the list.
enum GapPickBadge { none, linked, outOfPeriod }

/// « Déjà liée » for a candidate linked to something, « Hors période » for a
/// free one before the start of the review.
GapPickBadge pickBadge(GapReviewState state, GapLine candidate) {
  if (candidate.entry != null && candidate.bank != null) {
    return GapPickBadge.linked;
  }
  return candidate.day.isBefore(_day(state.from))
      ? GapPickBadge.outOfPeriod
      : GapPickBadge.none;
}

/// What associating to [candidate] undoes, null when it is free.
String? pickLinkedNote(
  AppLocalizations l10n,
  String locale,
  GapLine candidate,
) {
  final entry = candidate.entry;
  final bank = candidate.bank;
  if (entry == null || bank == null) return null;
  String day(DateTime d) => Period(PeriodUnit.day, d).label(locale);
  return candidate.key == entry.id
      ? l10n.gapLinkedToBank(bank.rawLabel, day(bank.bookingDate))
      : l10n.gapLinkedToEntry(entry.label, day(entry.date));
}

/// Cents between the amounts of [picked] and [candidate].
int pickGap(GapLine picked, GapLine candidate) =>
    ((picked.bank ?? candidate.bank)!.amount -
            (picked.entry ?? candidate.entry)!.amount)
        .abs()
        .cents;

/// Days between the dates of [picked] and [candidate].
int pickDays(GapLine picked, GapLine candidate) =>
    daysBetween(picked.day, candidate.day).abs();
