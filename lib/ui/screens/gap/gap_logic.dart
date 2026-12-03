import '../../../application/gap_review.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/reconciliation/gap_review.dart';
import '../../../domain/reconciliation/reconciliation.dart';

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

/// The free lines on the other side of [picked], closest amount first, then
/// closest date. Pairs awaiting confirmation are not free.
List<GapLine> pickCandidates(GapReview review, GapLine picked) {
  final lines = picked.bank != null
      ? [
          for (final e in review.absentFromBank)
            GapLine(
              kind: GapLineKind.absent,
              key: e.id,
              day: _day(e.date),
              entry: e,
            ),
          for (final e in review.pendingAtBank)
            GapLine(
              kind: GapLineKind.pending,
              key: e.id,
              day: _day(e.date),
              entry: e,
            ),
        ]
      : [
          for (final m in review.missingInApp)
            GapLine(
              kind: GapLineKind.missing,
              key: m.bank.reference,
              day: _day(m.bank.bookingDate),
              bank: m.bank,
            ),
        ];
  final keyed =
      [for (final l in lines) (l, pickGap(picked, l), pickDays(picked, l))]
        ..sort((a, b) {
          final byAmount = a.$2.compareTo(b.$2);
          return byAmount != 0 ? byAmount : a.$3.compareTo(b.$3);
        });
  return [for (final k in keyed) k.$1];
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
