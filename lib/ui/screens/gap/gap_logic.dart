import '../../../application/gap_review.dart';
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
