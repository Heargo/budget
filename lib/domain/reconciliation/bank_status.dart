import '../model/transaction.dart';
import '../model/transaction_source.dart';
import 'reconciliation.dart';

/// Where an entry stands against the bank.
enum BankStatus { linked, pending, absent }

/// Max days between a bank transaction and the entry it is linked to.
const autoLinkToleranceDays = 3;

/// The bank status of [entry], or null when it has none (adjustment, future,
/// unlinked account, before [coverageStart], unlinked imported entry).
BankStatus? bankStatus(
  Transaction entry, {
  required bool accountLinked,
  required DateTime? coverageStart,
  required DateTime today,
}) {
  if (entry.source == TransactionSource.adjustment) return null;
  if (!accountLinked || coverageStart == null) return null;
  final age = daysBetween(today, entry.date);
  if (age < 0) return null;
  if (daysBetween(entry.date, coverageStart) < 0) return null;
  if (entry.bankReference != null) return BankStatus.linked;
  if (entry.source == TransactionSource.imported) return null;
  return age <= bankDateDaysAfter ? BankStatus.pending : BankStatus.absent;
}

/// The entry of the same amount closest in date to [bank] within
/// [autoLinkToleranceDays], the most recent on a tie.
Transaction? bestMatch(BankTransaction bank, Iterable<Transaction> entries) {
  Transaction? best;
  var bestGap = autoLinkToleranceDays + 1;
  for (final e in entries) {
    if (e.amount != bank.amount) continue;
    final gap = daysBetween(bank.bookingDate, e.date).abs();
    if (gap > autoLinkToleranceDays) continue;
    if (gap < bestGap || (gap == bestGap && e.date.isAfter(best!.date))) {
      best = e;
      bestGap = gap;
    }
  }
  return best;
}

class BankCounts {
  const BankCounts({
    required this.pending,
    required this.absent,
    required this.unentered,
  });

  final int pending;
  final int absent;
  final int unentered;
}

/// The counters of one linked account: [entries] and [bank] are its own.
BankCounts bankCounts(
  Iterable<Transaction> entries,
  Iterable<BankTransaction> bank, {
  required DateTime today,
}) {
  DateTime? coverage;
  for (final b in bank) {
    if (coverage == null || b.bookingDate.isBefore(coverage)) {
      coverage = b.bookingDate;
    }
  }
  var pending = 0;
  var absent = 0;
  for (final e in entries) {
    final status = bankStatus(
      e,
      accountLinked: true,
      coverageStart: coverage,
      today: today,
    );
    if (status == BankStatus.pending) pending++;
    if (status == BankStatus.absent) absent++;
  }
  final carried = {
    for (final e in entries)
      if (e.bankReference != null) e.bankReference,
  };
  return BankCounts(
    pending: pending,
    absent: absent,
    unentered: bank.where((b) => !carried.contains(b.reference)).length,
  );
}
