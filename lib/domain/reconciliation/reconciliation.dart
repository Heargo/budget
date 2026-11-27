import '../model/transaction.dart';
import '../model/transaction_source.dart';
import '../money.dart';

/// A transaction as booked by the bank, not yet in the ledger.
class BankTransaction {
  const BankTransaction({
    required this.reference,
    required this.accountId,
    required this.bookingDate,
    required this.amount,
    required this.rawLabel,
  });

  final String reference;
  final String accountId;
  final DateTime bookingDate;
  final Money amount;
  final String rawLabel;
}

/// A bank label pattern (`*` is a wildcard) learned to belong to a category.
class LearnedRule {
  const LearnedRule({required this.pattern, required this.categoryId});

  final String pattern;
  final String categoryId;

  bool matches(String label) {
    final source = pattern.split('*').map(RegExp.escape).join('.*');
    return RegExp('^$source\$', caseSensitive: false).hasMatch(label);
  }
}

const _accents = {
  'À': 'A',
  'Â': 'A',
  'Ä': 'A',
  'Ç': 'C',
  'É': 'E',
  'È': 'E',
  'Ê': 'E',
  'Ë': 'E',
  'Î': 'I',
  'Ï': 'I',
  'Ô': 'O',
  'Ö': 'O',
  'Ù': 'U',
  'Û': 'U',
  'Ü': 'U',
  'Ÿ': 'Y',
};
const _prefixes = {'CB', 'PRLV', 'VIR', 'SEPA'};
final _trailing = RegExp(r'^(\d+|\d{1,2}/\d{1,2}(/\d{2,4})?)$');

/// Uppercase, accent-free name with single spaces: for comparing names
/// typed in different places, case and accents aside.
String foldName(String raw) {
  final upper = raw.toUpperCase().split('').map((c) => _accents[c] ?? c).join();
  return upper.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).join(' ');
}

/// Uppercase, accent-free label without payment prefixes, trailing digits
/// or date.
String normalizeLabel(String raw) {
  final upper = raw.toUpperCase().split('').map((c) => _accents[c] ?? c).join();
  final tokens = upper
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  while (tokens.isNotEmpty && _prefixes.contains(tokens.first)) {
    tokens.removeAt(0);
  }
  while (tokens.isNotEmpty && _trailing.hasMatch(tokens.last)) {
    tokens.removeLast();
  }
  return tokens.join(' ');
}

class AutoMatch {
  const AutoMatch({required this.bank, required this.manual});

  final BankTransaction bank;
  final Transaction manual;
}

sealed class ReconciliationItem {
  const ReconciliationItem();
}

class NewTransactionItem extends ReconciliationItem {
  const NewTransactionItem({required this.bank, this.suggestedCategoryId});

  final BankTransaction bank;
  final String? suggestedCategoryId;
}

class AmountMismatchItem extends ReconciliationItem {
  const AmountMismatchItem({required this.bank, required this.manual});

  final BankTransaction bank;
  final Transaction manual;
}

class LabelToLinkItem extends ReconciliationItem {
  const LabelToLinkItem({required this.bank, required this.candidates});

  final BankTransaction bank;
  final List<Transaction> candidates;
}

class InternalTransferItem extends ReconciliationItem {
  const InternalTransferItem({required this.outgoing, required this.incoming});

  final BankTransaction outgoing;
  final BankTransaction incoming;
}

class MissingEntryItem extends ReconciliationItem {
  const MissingEntryItem({required this.manual});

  final Transaction manual;
}

class ReconciliationResult {
  const ReconciliationResult({required this.autoMatches, required this.items});

  final List<AutoMatch> autoMatches;
  final List<ReconciliationItem> items;
}

const _dateTolerance = 3;
const _missingAfterDays = 5;

int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  a.year,
  a.month,
  a.day,
).difference(DateTime.utc(b.year, b.month, b.day)).inDays;

LearnedRule? _ruleFor(BankTransaction bank, List<LearnedRule> rules) {
  for (final rule in rules) {
    if (rule.matches(normalizeLabel(bank.rawLabel))) return rule;
  }
  return null;
}

bool _sameLabel(
  BankTransaction bank,
  Transaction manual,
  List<LearnedRule> rules,
) {
  final b = normalizeLabel(bank.rawLabel);
  final m = normalizeLabel(manual.label);
  if (b.isNotEmpty && m.isNotEmpty && (b.contains(m) || m.contains(b))) {
    return true;
  }
  final rule = _ruleFor(bank, rules);
  return rule != null && manual.categoryId == rule.categoryId;
}

/// Matches bank transactions against manual entries as of [today].
ReconciliationResult reconcile({
  required List<BankTransaction> bank,
  required List<Transaction> manual,
  required List<LearnedRule> rules,
  required DateTime today,
}) {
  final autoMatches = <AutoMatch>[];
  final items = <ReconciliationItem>[];
  final claimed = <String>{};
  final referenced = <String>{};
  final leftovers = <BankTransaction>[];

  final pool = manual.where((m) => m.bankReference == null).toList();

  final unmatched = <BankTransaction>[];
  for (final b in bank) {
    final free = pool.where((m) => !claimed.contains(m.id)).toList();
    final candidates = free
        .where(
          (m) =>
              m.accountId == b.accountId &&
              m.amount == b.amount &&
              _daysBetween(b.bookingDate, m.date).abs() <= _dateTolerance,
        )
        .toList();
    if (candidates.isEmpty) {
      unmatched.add(b);
      continue;
    }
    final strong = candidates.where((m) => _sameLabel(b, m, rules)).toList();
    if (strong.length == 1) {
      claimed.add(strong.single.id);
      autoMatches.add(AutoMatch(bank: b, manual: strong.single));
    } else {
      referenced.addAll(candidates.map((m) => m.id));
      items.add(LabelToLinkItem(bank: b, candidates: candidates));
    }
  }

  for (final b in unmatched) {
    final mismatch = pool
        .where(
          (m) =>
              !claimed.contains(m.id) &&
              !referenced.contains(m.id) &&
              m.accountId == b.accountId &&
              _daysBetween(b.bookingDate, m.date).abs() <= _dateTolerance &&
              _sameLabel(b, m, rules),
        )
        .toList();
    if (mismatch.isEmpty) {
      leftovers.add(b);
      continue;
    }
    claimed.add(mismatch.first.id);
    items.add(AmountMismatchItem(bank: b, manual: mismatch.first));
  }

  final paired = <String>{};
  for (final out in leftovers.where((b) => b.amount.cents < 0)) {
    for (final inn in leftovers.where((b) => b.amount.cents > 0)) {
      if (paired.contains(out.reference) || paired.contains(inn.reference)) {
        continue;
      }
      if (out.accountId != inn.accountId &&
          out.amount == -inn.amount &&
          _daysBetween(out.bookingDate, inn.bookingDate) == 0) {
        paired
          ..add(out.reference)
          ..add(inn.reference);
        items.add(InternalTransferItem(outgoing: out, incoming: inn));
      }
    }
  }
  for (final b in leftovers.where((b) => !paired.contains(b.reference))) {
    items.add(
      NewTransactionItem(
        bank: b,
        suggestedCategoryId: _ruleFor(b, rules)?.categoryId,
      ),
    );
  }

  for (final m in pool) {
    if (claimed.contains(m.id) || referenced.contains(m.id)) continue;
    // An imported entry is never reported as missing: the bank may predate it.
    if (m.source != TransactionSource.imported &&
        _daysBetween(today, m.date) >= _missingAfterDays) {
      items.add(MissingEntryItem(manual: m));
    }
  }

  return ReconciliationResult(autoMatches: autoMatches, items: items);
}
