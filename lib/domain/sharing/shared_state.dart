/// The shared state of a joint account (ADR 0008): pure JSON records.
library;

import 'package:collection/collection.dart';

/// Version of the messages and of the state they carry.
const sharingVersion = 1;

/// The fields of one record: the account, an operation or a payment.
typedef Rec = Map<String, Object?>;

/// Records by key: [accountKey], `op:<id>` or `sp:<id>`.
typedef SharedState = Map<String, Rec>;

const accountKey = 'account';
const operationPrefix = 'op:';
const paymentPrefix = 'sp:';
const personPrefix = 'person:';

/// Reserved field, never merged: whether this phone has the other account of
/// a transfer ([sideOwn]) or not ([sideFar]).
const sideField = '~side';
const sideOwn = 'own';
const sideFar = 'far';

/// Identifier of the record behind [key].
String recordIdOf(String key) => key.substring(3);

const _equality = DeepCollectionEquality();

bool sameValue(Object? a, Object? b) => _equality.equals(a, b);

/// Equality of two records, their side aside.
bool sameRecord(Rec? a, Rec? b) {
  if (a == null || b == null) return a == b;
  return {
    ...a.keys,
    ...b.keys,
  }.where((f) => f != sideField).every((f) => sameValue(a[f], b[f]));
}

// A `bank` value is `{ref, date, amount, raw, entry}`: the reference of a
// transaction, what it says, and whether the reference is known to be an
// `entry_reference` (null when unknown).

/// Whether the reference of [bank] is to be taken for an `entry_reference`:
/// when unknown, any but the one Budget makes itself.
bool _mayBeEntryReference(Map<String, Object?> bank) =>
    bank['entry'] as bool? ??
    !(bank['ref']! as String).startsWith('budget-fallback:');

/// Whether two `bank` values are the same transaction by what it says. Two
/// `entry_reference` are never recognised this way: the same purchase twice in
/// a day says the same.
bool sameBankLine(Map<String, Object?> a, Map<String, Object?> b) =>
    a['raw'] != null &&
    a['raw'] == b['raw'] &&
    a['date'] == b['date'] &&
    a['amount'] == b['amount'] &&
    !(_mayBeEntryReference(a) && _mayBeEntryReference(b));

/// Whether two `bank` values are the same link, however much is known of the
/// reference.
bool sameBankLink(Object? a, Object? b) {
  Object? link(Object? bank) => bank is Map<String, Object?>
      ? [bank['ref'], bank['date'], bank['amount'], bank['raw']]
      : bank;
  return sameValue(link(a), link(b));
}

SharedState copyState(SharedState state) => {
  for (final e in state.entries) e.key: Rec.of(e.value),
};

/// Number of records that differ between [a] and [b].
int differences(
  SharedState a,
  SharedState b, {
  Set<String> except = const {},
}) => {
  ...a.keys,
  ...b.keys,
}.where((k) => !except.contains(k) && !sameRecord(a[k], b[k])).length;

/// The label of a transfer with an account that is not shared: a label naming
/// that account is replaced.
String sharedTransferLabel(String label, Iterable<String> privateNames) {
  if (!namesAccount(label, privateNames) && !label.contains('→')) return label;
  return 'Virement';
}

bool namesAccount(String text, Iterable<String> names) {
  final folded = text.toUpperCase();
  return names.any(
    (n) => n.trim().isNotEmpty && folded.contains(n.trim().toUpperCase()),
  );
}
