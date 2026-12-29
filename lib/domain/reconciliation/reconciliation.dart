import '../model/category.dart';
import '../model/transaction.dart';
import '../money.dart';

/// A transaction as booked by the bank, not yet in the ledger.
class BankTransaction {
  const BankTransaction({
    required this.reference,
    required this.accountId,
    required this.bookingDate,
    required this.amount,
    required this.rawLabel,
    this.isEntryReference,
  });

  final String reference;

  /// Whether [reference] is the bank's `entry_reference`, the same for every
  /// reader of the account; null for a line stored before this was kept.
  final bool? isEntryReference;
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

/// The bank balance of an account differs from the app balance.
class BalanceGapItem extends ReconciliationItem {
  const BalanceGapItem({
    required this.accountId,
    required this.bankBalance,
    required this.appBalance,
  });

  final String accountId;
  final Money bankBalance;
  final Money appBalance;
}

class ReconciliationResult {
  const ReconciliationResult({required this.autoMatches});

  final List<AutoMatch> autoMatches;
}

/// How many days the bank date may precede the manual entry's date.
const bankDateDaysBefore = 2;

/// How many days the bank date may follow the manual entry's date.
const bankDateDaysAfter = 5;

/// Whether [bankDate] falls in [manualDate] - 2 days .. + 5 days.
bool _inWindow(DateTime bankDate, DateTime manualDate) {
  final d = daysBetween(bankDate, manualDate);
  return d >= -bankDateDaysBefore && d <= bankDateDaysAfter;
}

int daysBetween(DateTime a, DateTime b) => DateTime.utc(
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

/// The category the learned rules file [bank] under, if any.
/// A rule matches the label as the bank writes it or without its prefixes.
String? learnedCategoryFor(BankTransaction bank, List<LearnedRule> rules) {
  for (final rule in rules) {
    if (rule.matches(bank.rawLabel)) return rule.categoryId;
  }
  return _ruleFor(bank, rules)?.categoryId;
}

/// The category proposed to file [bank] under: the learned one, else the
/// miscellaneous one, else the first of its type.
Category? proposedCategory(
  BankTransaction bank,
  List<LearnedRule> rules,
  List<Category> categories,
) => fallbackCategory(
  bank.amount,
  categories,
  learned: learnedCategoryFor(bank, rules),
);

/// The category an operation of [amount] is filed under: [learned] if usable,
/// else the miscellaneous one (Divers / Autre revenu), else the first of its
/// type.
Category? fallbackCategory(
  Money amount,
  List<Category> categories, {
  String? learned,
}) {
  final type = amount.cents < 0 ? CategoryType.expense : CategoryType.income;
  final usable = categories
      .where((c) => c.type == type && !c.archived)
      .toList();
  for (final c in usable) {
    if (c.id == learned) return c;
  }
  const misc = {'DIVERS', 'OTHER', 'MISC', 'AUTRE REVENU', 'OTHER INCOME'};
  for (final c in usable) {
    if (misc.contains(foldName(c.name))) return c;
  }
  return usable.firstOrNull;
}

bool sameLabel(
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

/// The entry strictly closest in date to [b], or null if none or tied.
Transaction? _closestUnique(BankTransaction b, List<Transaction> strong) {
  if (strong.isEmpty) return null;
  int dist(Transaction m) => daysBetween(b.bookingDate, m.date).abs();
  final min = strong.map(dist).reduce((a, c) => a < c ? a : c);
  final closest = strong.where((m) => dist(m) == min).toList();
  return closest.length == 1 ? closest.single : null;
}

/// Matches bank transactions against manual entries: only the unambiguous
/// pairs (same account, amount, label and a close date) are made.
ReconciliationResult reconcile({
  required List<BankTransaction> bank,
  required List<Transaction> manual,
  required List<LearnedRule> rules,
  required DateTime today,
}) {
  final autoMatches = <AutoMatch>[];
  final claimed = <String>{};
  final pool = manual.where((m) => m.bankReference == null).toList();

  for (final b in bank) {
    final candidates = pool
        .where(
          (m) =>
              !claimed.contains(m.id) &&
              m.accountId == b.accountId &&
              m.amount == b.amount &&
              _inWindow(b.bookingDate, m.date),
        )
        .toList();
    final strong = candidates.where((m) => sameLabel(b, m, rules)).toList();
    final best = _closestUnique(b, strong);
    if (best != null) {
      claimed.add(best.id);
      autoMatches.add(AutoMatch(bank: b, manual: best));
    }
  }

  return ReconciliationResult(autoMatches: autoMatches);
}
