/// Three-way merge and union of two histories (ADR 0008). Pure functions.
library;

import '../model/scheduled_payment.dart';
import '../money.dart';
import '../recurrence/recurrence.dart';
import 'shared_state.dart';
import 'wire.dart' show formatDay, parseDay;

/// The role of the phone that showed the QR code, and of the other one.
const hostRole = 'host';
const guestRole = 'guest';

String otherRole(String role) => role == hostRole ? guestRole : hostRole;

/// Which phone's value a user kept, and when.
typedef Choice = ({String winner, DateTime at});

/// A field (or, with a null [field], a whole record) the two phones disagree
/// on. [theirs] is the value of the other phone.
class Clash {
  const Clash(this.record, this.field, {this.choice, this.theirs});

  final String record;
  final String? field;
  final Choice? choice;
  final Object? theirs;

  String get id => '$record|${field ?? ''}';
}

/// The open disagreements of both phones; of two choices the latest wins.
Map<String, Clash> openClashes(Iterable<Clash> clashes) {
  final result = <String, Clash>{};
  for (final c in clashes) {
    final known = result[c.id]?.choice;
    final choice = c.choice;
    if (result.containsKey(c.id) &&
        (choice == null || (known != null && !choice.at.isAfter(known.at)))) {
      continue;
    }
    result[c.id] = c;
  }
  return result;
}

class Merge {
  final SharedState local = {};
  final SharedState remote = {};

  /// Open disagreements, [Clash.theirs] being the remote value.
  final clashes = <Clash>[];

  /// The same disagreements, [Clash.theirs] being the local value.
  final mirrored = <Clash>[];

  /// The choices applied by this merge.
  final resolved = <Clash>[];

  void _keep(String key, String? field, Object? mine, Object? theirs) {
    clashes.add(Clash(key, field, theirs: theirs));
    mirrored.add(Clash(key, field, theirs: mine));
  }
}

/// Fields decided without asking: the host's value wins.
const _automatic = {'bank', 'source', 'scheduled', 'transfer', 'kind'};

/// Fields of a transfer only the phone with both accounts may change.
const _locked = {
  'amount',
  'date',
  'kind',
  'start',
  'every',
  'unit',
  'end',
  'shift',
};

/// Merges [local] and [remote] from their common ancestor [base]. [open] are
/// the disagreements already known.
Merge mergeStates({
  required SharedState local,
  required SharedState remote,
  required SharedState base,
  required Map<String, Clash> open,
  required String localRole,
}) {
  final mine = copyState(local);
  final theirs = copyState(remote);
  _mergeBankDuplicates(mine, theirs, base);
  final merge = Merge();
  final keys = {...mine.keys, ...theirs.keys, ...base.keys}.toList()..sort();
  for (final key in keys) {
    _mergeRecord(
      merge,
      key,
      mine[key],
      theirs[key],
      base[key],
      open,
      localRole,
    );
  }
  return merge;
}

/// Which side has both accounts of a transfer: true local, false remote,
/// null when the record is not locked.
bool? _ownerIsLocal(Rec? l, Rec? r) {
  if (l?[sideField] == sideOwn) return true;
  if (r?[sideField] == sideOwn) return false;
  final localFar = l?[sideField] == sideFar;
  final remoteFar = r?[sideField] == sideFar;
  if (localFar == remoteFar) return null;
  return !localFar;
}

void _mergeRecord(
  Merge merge,
  String key,
  Rec? l,
  Rec? r,
  Rec? b,
  Map<String, Clash> open,
  String localRole,
) {
  void put(Rec? forLocal, Rec? forRemote) {
    if (forLocal != null) merge.local[key] = forLocal;
    if (forRemote != null) merge.remote[key] = forRemote;
  }

  // Each phone keeps its own side flag.
  Rec? flagged(Rec? value, Rec? side) => value == null
      ? null
      : {
          for (final e in value.entries)
            if (e.key != sideField) e.key: e.value,
          if (side?[sideField] != null) sideField: side![sideField],
        };

  final ownerIsLocal = _ownerIsLocal(l, r);
  final owner = ownerIsLocal == null ? null : (ownerIsLocal ? l : r);
  if (ownerIsLocal != null && b != null && owner == null) return;
  if (ownerIsLocal != null && owner != null && (l == null || r == null)) {
    put(flagged(owner, l), flagged(owner, r));
    return;
  }

  if (l == null && r == null) return;
  final known = open.values.where((c) => c.record == key).toList();

  if (l == null || r == null) {
    final present = l ?? r;
    final whole = open['$key|'];
    final choice = whole?.choice;
    if (choice != null) {
      final value = choice.winner == localRole ? l : r;
      put(flagged(value, l), flagged(value, r));
      merge.resolved.add(whole!);
    } else if (known.isEmpty && b == null) {
      put(flagged(present, l), flagged(present, r));
    } else if (known.isEmpty && sameRecord(present, b)) {
      return;
    } else {
      put(flagged(l, l), flagged(r, r));
      merge._keep(key, null, l, r);
    }
    return;
  }

  final forLocal = <String, Object?>{};
  final forRemote = <String, Object?>{};
  final later = _later(l['through'], r['through']);
  for (final field in {...l.keys, ...r.keys}) {
    if (field == sideField) continue;
    final a = l[field];
    final z = r[field];
    void both(Object? value) {
      forLocal[field] = value;
      forRemote[field] = value;
    }

    final clash = open['$key|$field'];
    final choice = clash?.choice;
    if (sameValue(a, z)) {
      both(a);
    } else if (ownerIsLocal != null && _locked.contains(field)) {
      both(ownerIsLocal ? a : z);
    } else if (later != null && (field == 'through' || field == 'shift')) {
      both(later ? a : z);
    } else if (clash != null && choice != null) {
      both(choice.winner == localRole ? a : z);
      merge.resolved.add(clash);
    } else if (clash == null && b != null && sameValue(z, b[field])) {
      both(a);
    } else if (clash == null && b != null && sameValue(a, b[field])) {
      both(z);
    } else if (_automatic.contains(field)) {
      both(localRole == hostRole ? a : z);
    } else {
      forLocal[field] = a;
      forRemote[field] = z;
      merge._keep(key, field, a, z);
    }
  }
  put(flagged(forLocal, l), flagged(forRemote, r));
}

/// True when the first date is the later one, false for the second, null
/// when they are equal. Dates are `yyyy-MM-dd`.
bool? _later(Object? a, Object? b) {
  if (a == b) return null;
  if (a is! String) return false;
  if (b is! String) return true;
  return a.compareTo(b) > 0;
}

bool _isOperation(String key) => key.startsWith(operationPrefix);

bool _sameReference(Rec a, Rec b) {
  final x = a['bank'] as Map<String, Object?>?;
  final y = b['bank'] as Map<String, Object?>?;
  return x != null &&
      y != null &&
      x['ref'] == y['ref'] &&
      a['amount'] == b['amount'];
}

bool _sameBankLine(Rec a, Rec b) {
  final x = a['bank'] as Map<String, Object?>?;
  final y = b['bank'] as Map<String, Object?>?;
  return x != null &&
      y != null &&
      a['amount'] == b['amount'] &&
      sameBankLine(x, y);
}

/// Two purchases: the bank gave each its own `entry_reference`.
bool _twoEntries(Rec a, Rec b) {
  final x = a['bank'] as Map<String, Object?>?;
  final y = b['bank'] as Map<String, Object?>?;
  return x?['entry'] == true && y?['entry'] == true && x!['ref'] != y!['ref'];
}

/// Two movements each with its other account on its phone are two movements
/// of money: they are never one operation.
bool _bothOwn(Rec a, Rec b) =>
    a[sideField] == sideOwn && b[sideField] == sideOwn;

/// Pairs the keys of [first] and [second], one for one, by each rule in turn.
List<(String, String)> _pairs(
  SharedState left,
  Iterable<String> first,
  SharedState right,
  Iterable<String> second,
  List<bool Function(String, Rec, String, Rec)> rules,
) {
  final a = first.toList()..sort();
  final b = second.toList()..sort();
  final pairs = <(String, String)>[];
  for (final matches in rules) {
    for (final x in [...a]) {
      for (final y in b) {
        if (!matches(x, left[x]!, y, right[y]!)) continue;
        pairs.add((x, y));
        a.remove(x);
        b.remove(y);
        break;
      }
    }
  }
  return pairs;
}

/// An entry typed by hand wins over one created by the bank; a transfer
/// with its other account here wins over both.
int _rank(Rec r) => r[sideField] != null
    ? 2
    : r['source'] != 'bank'
    ? 1
    : 0;

/// A bank transaction entered twice becomes one operation: one both phones
/// know, that one of them has just linked, absorbs the one the other phone
/// created from it; else two new ones, one on each side.
void _mergeBankDuplicates(
  SharedState local,
  SharedState remote,
  SharedState base,
) {
  List<String> fresh(SharedState of, SharedState other) => [
    for (final k in of.keys)
      if (_isOperation(k) && !other.containsKey(k) && !base.containsKey(k)) k,
  ];
  _absorbIntoLinked(local, remote, fresh(remote, local), base);
  _absorbIntoLinked(remote, local, fresh(local, remote), base);
  final pairs = _pairs(
    local,
    fresh(local, remote),
    remote,
    fresh(remote, local),
    [(_, a, _, b) => _sameReference(a, b), (_, a, _, b) => _sameBankLine(a, b)],
  );
  for (final (mine, theirs) in pairs) {
    final a = local[mine]!;
    final b = remote[theirs]!;
    if (a[sideField] != null && b[sideField] != null) continue;
    final keepMine = _rank(a) != _rank(b)
        ? _rank(a) > _rank(b)
        : mine.compareTo(theirs) < 0;
    final kept = keepMine ? a : b;
    final lost = keepMine ? b : a;
    kept['category'] ??= lost['category'];
    kept['person'] ??= lost['person'];
    (keepMine ? remote : local).remove(keepMine ? theirs : mine);
  }
}

/// The operations both know whose bank link is new on [linked] absorb those
/// [other] created from the same transaction, [created]. A movement of a
/// transfer with its other account on [other] stays: removing it would take
/// the movement of that account with it.
void _absorbIntoLinked(
  SharedState linked,
  SharedState other,
  List<String> created,
  SharedState base,
) {
  final known = [
    for (final k in linked.keys)
      if (_isOperation(k) &&
          other.containsKey(k) &&
          !sameBankLink(linked[k]!['bank'], base[k]?['bank']) &&
          sameBankLink(other[k]!['bank'], base[k]?['bank']))
        k,
  ];
  final pairs = _pairs(
    linked,
    known,
    other,
    created.where((k) => other[k]![sideField] != sideOwn),
    [(_, a, _, b) => _sameReference(a, b), (_, a, _, b) => _sameBankLine(a, b)],
  );
  for (final (kept, lost) in pairs) {
    final absorbed = other[lost]!;
    for (final field in ['category', 'person']) {
      if (linked[kept]![field] != null || other[kept]![field] != null) continue;
      linked[kept]![field] = absorbed[field];
      other[kept]![field] = absorbed[field];
    }
    other.remove(lost);
  }
}

class Union {
  Union(this.state, this.renames, {required this.received, required this.sent});

  final SharedState state;

  /// Identifiers of the guest's operations absorbed by one of the host's.
  final Map<String, String> renames;

  /// Operations only the host had, and only the guest had.
  final int received;
  final int sent;

  int merged = 0;
}

bool _isPayment(String key) => key.startsWith(paymentPrefix);

/// The next due date of a payment record, those up to [through] being made.
String? _nextDue(Rec p, Object? through) {
  final shift = p['shift'] as Map<String, Object?>?;
  final next = ScheduledPayment(
    id: '',
    accountId: '',
    amount: const Money(0),
    label: '',
    kind: ScheduledPaymentKind.bill,
    recurrence: Recurrence(
      start: parseDay(p['start']! as String),
      interval: Interval(
        p['every']! as int,
        IntervalUnit.values.byName(p['unit']! as String),
      ),
      end: const RecurrenceEnd.never(),
    ),
    materializedThrough: through == null ? null : parseDay(through as String),
    shift: shift == null
        ? null
        : (
            from: parseDay(shift['from']! as String),
            to: parseDay(shift['to']! as String),
          ),
  ).nextDue;
  return next == null ? null : formatDay(next);
}

/// The same payment entered on both phones: same kind, amount, rhythm and
/// next due date. A transfer the guest makes from an account of its own stays:
/// it is another movement of money.
bool _samePayment(Rec a, Rec b) {
  if (a['kind'] != b['kind'] ||
      a['amount'] != b['amount'] ||
      a['every'] != b['every'] ||
      a['unit'] != b['unit'] ||
      b[sideField] == sideOwn) {
    return false;
  }
  final through = _later(a['through'], b['through']) == false
      ? b['through']
      : a['through'];
  return _nextDue(a, through) == _nextDue(b, through);
}

/// Reunites the history of [guest] with the one of [host]: the same
/// identifier, else the same bank reference, else the same date and amount.
/// The settings of the account are the host's, and so is a scheduled payment
/// both had: the guest's operations follow it.
Union uniteStates(SharedState host, SharedState given) {
  final payments = _pairs(
    host,
    host.keys.where(_isPayment),
    given,
    given.keys.where(_isPayment),
    [(x, _, y, _) => x == y, (_, a, _, b) => _samePayment(a, b)],
  );
  final paymentIds = {
    for (final (x, y) in payments) recordIdOf(y): recordIdOf(x),
  };
  final guest = {
    for (final e in given.entries)
      e.key: paymentIds.containsKey(e.value['scheduled'])
          ? {...e.value, 'scheduled': paymentIds[e.value['scheduled']]}
          : e.value,
  };
  final hostKeys = host.keys.where(_isOperation);
  final guestKeys = guest.keys.where(_isOperation);
  final pairs = _pairs(host, hostKeys, guest, guestKeys, [
    (x, _, y, _) => x == y,
    (_, a, _, b) => !_bothOwn(a, b) && _sameReference(a, b),
    (_, a, _, b) =>
        !_bothOwn(a, b) &&
        !_twoEntries(a, b) &&
        a['date'] == b['date'] &&
        a['amount'] == b['amount'] &&
        a['label'] == b['label'],
    (_, a, _, b) =>
        !_bothOwn(a, b) &&
        !_twoEntries(a, b) &&
        a['date'] == b['date'] &&
        a['amount'] == b['amount'],
  ]);
  final state = copyState(host);
  final renames = <String, String>{};
  for (final (x, y) in pairs) {
    if (x != y) renames[recordIdOf(y)] = recordIdOf(x);
    final kept = state[x]!;
    final other = guest[y]!;
    if (kept['source'] == 'bank' && other['source'] != 'bank') {
      for (final f in ['label', 'source', 'category', 'person']) {
        kept[f] = other[f] ?? kept[f];
      }
    }
    for (final f in ['category', 'person', 'bank', 'transfer', 'scheduled']) {
      kept[f] ??= other[f];
    }
    if (other[sideField] == sideOwn && kept[sideField] != sideOwn) {
      kept['transfer'] = other['transfer'];
    }
  }
  for (final (x, y) in payments) {
    if (_later(state[x]!['through'], guest[y]!['through']) == false) {
      state[x]!['through'] = guest[y]!['through'];
    }
  }
  final matched = {
    for (final (_, y) in pairs) y,
    for (final (_, y) in payments) y,
  };
  var sent = 0;
  for (final e in guest.entries) {
    if (e.key == accountKey || matched.contains(e.key)) continue;
    if (state.containsKey(e.key)) continue;
    state[e.key] = Rec.of(e.value)..remove(sideField);
    if (_isOperation(e.key)) sent++;
  }
  return Union(
    state,
    renames,
    received: hostKeys.length - pairs.length,
    sent: sent,
  )..merged = pairs.length;
}
