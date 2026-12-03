import '../model/transaction.dart';
import '../model/transaction_source.dart';
import '../money.dart';
import 'reconciliation.dart';

/// An entry paired with a bank transaction. [offsetDays] is bank date minus
/// entry date.
class GapPair {
  const GapPair({
    required this.entry,
    required this.bank,
    required this.offsetDays,
  });

  final Transaction entry;
  final BankTransaction bank;
  final int offsetDays;
}

/// A bank transaction with no entry, and the closest same-amount entry left
/// outside the tolerance, if any (days in absolute value).
class GapMissing {
  const GapMissing({
    required this.bank,
    this.nearestEntry,
    this.nearestEntryDays,
  });

  final BankTransaction bank;
  final Transaction? nearestEntry;
  final int? nearestEntryDays;
}

/// The gap between the app balance and the bank balance, split by cause.
class GapBreakdown {
  const GapBreakdown({
    required this.gap,
    required this.missing,
    required this.absent,
    required this.pending,
    required this.beforePeriod,
    required this.isExplained,
  });

  final Money gap;
  final Money missing;
  final Money absent;
  final Money pending;
  final Money beforePeriod;
  final bool isExplained;
}

class GapReview {
  const GapReview({
    required this.confirmed,
    required this.pointed,
    required this.toConfirm,
    required this.missingInApp,
    required this.pendingAtBank,
    required this.absentFromBank,
  });

  final List<GapPair> confirmed;
  final List<GapPair> pointed;
  final List<GapPair> toConfirm;
  final List<GapMissing> missingInApp;
  final List<Transaction> pendingAtBank;
  final List<Transaction> absentFromBank;

  GapBreakdown breakdown({
    required Money appBalance,
    required Money bankBalance,
  }) {
    final gap = appBalance - bankBalance;
    final missing = missingInApp.fold(
      const Money(0),
      (sum, m) => sum - m.bank.amount,
    );
    final absent = absentFromBank.fold(
      const Money(0),
      (sum, e) => sum + e.amount,
    );
    final pending = pendingAtBank.fold(
      const Money(0),
      (sum, e) => sum + e.amount,
    );
    final before = gap - missing - absent - pending;
    return GapBreakdown(
      gap: gap,
      missing: missing,
      absent: absent,
      pending: pending,
      beforePeriod: before,
      isExplained:
          before.cents == 0 &&
          toConfirm.isEmpty &&
          missingInApp.isEmpty &&
          absentFromBank.isEmpty,
    );
  }
}

/// Points the entries of [accountId] against the bank history, from [from]
/// to [today] inclusive.
GapReview pointAccount({
  required String accountId,
  required List<Transaction> entries,
  required List<BankTransaction> bank,
  required DateTime from,
  required DateTime today,
  int toleranceDays = 7,
  Set<(String entryId, String bankReference)> rejected = const {},
  List<LearnedRule> rules = const [],
}) {
  bool inPeriod(DateTime d) =>
      daysBetween(d, from) >= 0 && daysBetween(today, d) >= 0;

  // An adjustment waits for no bank transaction: it is never paired, pending
  // or absent. It still counts in the app balance.
  final inEntries = entries
      .where(
        (e) =>
            e.accountId == accountId &&
            e.source != TransactionSource.adjustment &&
            inPeriod(e.date),
      )
      .toList();
  final inBank = bank
      .where((b) => b.accountId == accountId && inPeriod(b.bookingDate))
      .toList();

  final usedEntries = <String>{};
  final usedBank = <String>{};

  final confirmed = <GapPair>[];
  for (final e in inEntries) {
    final ref = e.bankReference;
    if (ref == null) continue;
    for (final b in inBank) {
      if (b.reference == ref && !usedBank.contains(ref)) {
        usedEntries.add(e.id);
        usedBank.add(ref);
        confirmed.add(
          GapPair(
            entry: e,
            bank: b,
            offsetDays: daysBetween(b.bookingDate, e.date),
          ),
        );
        break;
      }
    }
  }

  // Oldest bank transaction first, each taking its best free entry: close
  // label first, then closest date.
  final pointed = <GapPair>[];
  final toConfirm = <GapPair>[];
  final oldestFirst = inBank.toList()
    ..sort((a, b) => a.bookingDate.compareTo(b.bookingDate));
  for (final b in oldestFirst) {
    if (usedBank.contains(b.reference)) continue;
    Transaction? best;
    var bestStrong = false;
    var bestOffset = 0;
    for (final e in inEntries) {
      if (usedEntries.contains(e.id) || e.amount != b.amount) continue;
      if (rejected.contains((e.id, b.reference))) continue;
      final offset = daysBetween(b.bookingDate, e.date);
      if (offset.abs() > toleranceDays) continue;
      final strong = sameLabel(b, e, rules);
      final better =
          best == null ||
          (strong && !bestStrong) ||
          (strong == bestStrong && offset.abs() < bestOffset.abs());
      if (better) {
        best = e;
        bestStrong = strong;
        bestOffset = offset;
      }
    }
    if (best == null) continue;
    usedEntries.add(best.id);
    usedBank.add(b.reference);
    (bestStrong ? pointed : toConfirm).add(
      GapPair(entry: best, bank: b, offsetDays: bestOffset),
    );
  }

  final freeEntries = inEntries
      .where((e) => !usedEntries.contains(e.id))
      .toList();

  final missing = <GapMissing>[];
  for (final b in inBank.where((b) => !usedBank.contains(b.reference))) {
    Transaction? nearest;
    int? nearestDays;
    for (final e in freeEntries) {
      if (e.amount != b.amount || rejected.contains((e.id, b.reference))) {
        continue;
      }
      final d = daysBetween(b.bookingDate, e.date).abs();
      if (nearestDays == null || d < nearestDays) {
        nearest = e;
        nearestDays = d;
      }
    }
    missing.add(
      GapMissing(bank: b, nearestEntry: nearest, nearestEntryDays: nearestDays),
    );
  }

  final pending = <Transaction>[];
  final absent = <Transaction>[];
  for (final e in freeEntries) {
    (daysBetween(today, e.date) <= bankDateDaysAfter ? pending : absent).add(e);
  }

  return GapReview(
    confirmed: confirmed,
    pointed: pointed,
    toConfirm: toConfirm,
    missingInApp: missing,
    pendingAtBank: pending,
    absentFromBank: absent,
  );
}
