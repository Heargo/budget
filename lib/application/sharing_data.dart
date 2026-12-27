import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/color_ref.dart';
import '../domain/model/joint_people.dart';
import '../domain/model/person.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/reconciliation.dart';
import '../domain/recurrence/recurrence.dart';
import '../domain/sharing/shared_state.dart';
import '../domain/sharing/sharing_repository.dart';
import '../domain/sharing/wire.dart';
import 'joint_people.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Identifiers of the other phone's categories → local ones.
typedef Aliases = Map<String, String>;

/// Operation → the bank transaction it travels with, and the reference this
/// phone gave it.
typedef BankLinks = Map<String, Map<String, Object?>>;

/// Everything of the database the shared state is read from.
class _Books {
  _Books(
    this.accounts,
    this.operations,
    this.payments,
    this.categories,
    this.lines,
  );

  final Map<String, Account> accounts;
  final Map<String, Transaction> operations;
  final Map<String, ScheduledPayment> payments;
  final Map<String, Category> categories;

  /// Bank transactions of the shared account, by reference.
  final Map<String, BankTransaction> lines;
}

Future<_Books> _read(Ref ref, String accountId) async {
  final accounts = await ref.read(accountRepositoryProvider).watchAll().first;
  final operations = await ref
      .read(transactionRepositoryProvider)
      .watchAll()
      .first;
  final payments = await ref.read(scheduledPaymentRepositoryProvider).getAll();
  final categories = await ref
      .read(categoryRepositoryProvider)
      .watchAll()
      .first;
  final lines = await ref.read(bankSyncRepositoryProvider).known(accountId);
  return _Books(
    {for (final a in accounts) a.id: a},
    {for (final t in operations) t.id: t},
    {for (final p in payments) p.id: p},
    {for (final c in categories) c.id: c},
    {for (final l in lines) l.reference: l},
  );
}

bool _touches(ScheduledPayment p, String accountId) =>
    p.accountId == accountId || p.toAccountId == accountId;

Iterable<String> _names(Account? a) =>
    a == null ? const [] : [a.name, a.shortName];

Rec _account(Account a) => {
  'name': a.name,
  'openingBalance': a.openingBalance.cents,
  'monthlyBudget': a.monthlyBudget?.cents,
  for (final p in jointPeopleOf(a).people) '$personPrefix${p.id}': p.name,
};

Map<String, Object?> _lineOf(BankTransaction l) => {
  'ref': l.reference,
  'date': formatDay(l.bookingDate),
  'amount': l.amount.cents,
  'raw': l.rawLabel,
  'entry': l.isEntryReference,
};

/// Whether [line] is the transaction [bank] tells of, under another reference.
bool _isLineOf(BankTransaction line, Map<String, Object?> bank) =>
    sameBankLine(_lineOf(line), bank);

Rec _operation(_Books books, Transaction t, BankLinks links) {
  var label = t.label;
  String? side;
  Iterable<String> private = const [];
  if (t.transferId != null) {
    final facing = [
      for (final o in books.operations.values)
        if (o.transferId == t.transferId && o.id != t.id) o,
    ];
    side = facing.isEmpty ? sideFar : sideOwn;
    private = [for (final o in facing) ..._names(books.accounts[o.accountId])];
    if (side == sideOwn) label = sharedTransferLabel(label, private);
  }
  Map<String, Object?>? bank;
  final reference = t.bankReference;
  if (reference != null) {
    final link = links[t.id];
    final line = books.lines[reference];
    if (link != null && link['local'] == reference) {
      final shared = link['shared']! as Map<String, Object?>;
      bank = {...shared, 'entry': shared['entry']};
    } else if (line != null) {
      bank = _lineOf(line);
    } else {
      bank = {
        'ref': reference,
        'date': null,
        'amount': null,
        'raw': null,
        'entry': null,
      };
    }
    final raw = bank['raw'];
    if (raw is String && namesAccount(raw, private)) {
      bank = {...bank, 'raw': null};
    }
  }
  final payment = books.payments[t.scheduledPaymentId];
  return {
    'date': formatDay(t.date),
    'amount': t.amount.cents,
    'label': label,
    'person': t.personId,
    'category': books.categories.containsKey(t.categoryId)
        ? t.categoryId
        : null,
    'source': t.source.name,
    // Never the identifier of a payment of another account.
    'scheduled': payment == null || _touches(payment, t.accountId)
        ? t.scheduledPaymentId
        : null,
    'transfer': t.transferId,
    'bank': bank,
    sideField: ?side,
  };
}

Rec _payment(_Books books, ScheduledPayment p, String accountId) {
  var amount = p.amount.cents;
  var label = p.label;
  String? side;
  if (p.kind == ScheduledPaymentKind.transfer) {
    if (p.toAccountId == null) {
      side = sideFar;
    } else {
      side = sideOwn;
      final incoming = p.toAccountId == accountId;
      amount = incoming ? amount.abs() : -amount.abs();
      label = sharedTransferLabel(
        label,
        _names(books.accounts[incoming ? p.accountId : p.toAccountId]),
      );
    }
  }
  final end = p.recurrence.end;
  final through = p.materializedThrough;
  final shift = p.shift;
  return {
    'kind': p.kind.name,
    'amount': amount,
    'label': label,
    'person': p.personId,
    'category': books.categories.containsKey(p.categoryId)
        ? p.categoryId
        : null,
    'start': formatDay(p.recurrence.start),
    'every': p.recurrence.interval.n,
    'unit': p.recurrence.interval.unit.name,
    'end': switch (end) {
      NeverEnd() => {'kind': 'never'},
      UntilEnd() => {'kind': 'until', 'until': formatDay(end.date)},
      CountEnd() => {'kind': 'count', 'count': end.n},
    },
    'active': p.active,
    'through': through == null ? null : formatDay(through),
    'shift': shift == null
        ? null
        : {'from': formatDay(shift.from), 'to': formatDay(shift.to)},
    sideField: ?side,
  };
}

SharedState _project(_Books books, String accountId, BankLinks links) {
  final account = books.accounts[accountId];
  return {
    if (account != null) accountKey: _account(account),
    for (final t in books.operations.values)
      if (t.accountId == accountId)
        '$operationPrefix${t.id}': _operation(books, t, links),
    for (final p in books.payments.values)
      if (_touches(p, accountId))
        '$paymentPrefix${p.id}': _payment(books, p, accountId),
  };
}

/// The shared state of [accountId] as the database holds it now.
Future<SharedState> readSharedState(
  Ref ref,
  String accountId,
  BankLinks links,
) async => _project(await _read(ref, accountId), accountId, links);

/// The categories behind the identifiers [ids], with their [aliases].
Future<List<SharedCategory>> sharedCategories(
  Ref ref,
  Iterable<Object?> ids,
  Aliases aliases,
) async {
  final repository = ref.read(categoryRepositoryProvider);
  final result = <SharedCategory>[];
  for (final id in ids.whereType<String>().toSet().toList()..sort()) {
    final c = await repository.getById(id);
    if (c == null) continue;
    result.add(
      SharedCategory(
        id: c.id,
        aliases: [
          for (final e in aliases.entries)
            if (e.value == c.id) e.key,
        ]..sort(),
        name: c.name,
        type: c.type.name,
        icon: c.iconId,
        palette: c.colorRef.paletteIndex,
        argb: c.colorRef.argb,
      ),
    );
  }
  return result;
}

/// The local category of each incoming one: the one already here under its
/// identifier or an associated one; for an unknown one, the one of the same
/// type and name that no other stands for, else a new one. [aliases] learns
/// them. [shared] are the categories the two phones already have in common.
Future<Map<String, String>> localCategories(
  Ref ref,
  Map<String, SharedCategory> incoming,
  Aliases aliases, {
  Iterable<Object?> shared = const [],
}) async {
  final repository = ref.read(categoryRepositoryProvider);
  final all = await repository.watchAll().first;
  final known = {for (final c in all) c.id: c};
  final result = <String, String>{};
  for (final c in incoming.values) {
    final local = [
      c.id,
      aliases[c.id],
      for (final a in c.aliases) ...[a, aliases[a]],
    ].where((id) => known[id]?.type.name == c.type).firstOrNull;
    if (local != null) result[c.id] = local;
  }
  final taken = <Object?>{...aliases.values, ...result.values, ...shared};
  // The categories in use before the archived ones.
  final candidates = [
    ...all.where((l) => !l.archived),
    ...all.where((l) => l.archived),
  ];
  for (final c in incoming.values) {
    var local =
        result[c.id] ??
        candidates
            .where(
              (l) =>
                  !taken.contains(l.id) &&
                  l.type.name == c.type &&
                  foldName(l.name) == foldName(c.name),
            )
            .firstOrNull
            ?.id;
    if (local == null) {
      final category = Category(
        id: known.containsKey(c.id) ? _uuid.v4() : c.id,
        type: CategoryType.values.byName(c.type),
        name: c.name,
        iconId: c.icon,
        colorRef: c.argb != null
            ? ColorRef.custom(c.argb!)
            : ColorRef.palette(c.palette ?? 0),
        archived: false,
      );
      await repository.upsert(category);
      known[category.id] = category;
      local = category.id;
    }
    taken.add(local);
    if (local != c.id) aliases[c.id] = local;
    result[c.id] = local;
  }
  return result;
}

/// Refuses records that would reach outside [accountId]: the identifier of an
/// operation or payment of another account, or one of its transfers.
Future<void> checkScope(
  Ref ref,
  String accountId,
  Iterable<SharedState> states,
) async {
  final books = await _read(ref, accountId);
  final private = <String, Set<String>>{};
  for (final t in books.operations.values) {
    final transferId = t.transferId;
    if (transferId != null && t.accountId != accountId) {
      (private[transferId] ??= {}).add(t.id);
    }
  }
  for (final state in states) {
    for (final entry in state.entries) {
      if (entry.key == accountKey) continue;
      final id = recordIdOf(entry.key);
      if (entry.key.startsWith(operationPrefix)) {
        final local = books.operations[id];
        final transfer = entry.value['transfer'];
        if ((local != null && local.accountId != accountId) ||
            (private.containsKey(transfer) && local?.transferId != transfer)) {
          throw const FormatException('Outside the shared account');
        }
      } else {
        final local = books.payments[id];
        if (local != null && !_touches(local, accountId)) {
          throw const FormatException('Outside the shared account');
        }
      }
    }
  }
}

/// Writes what differs between the database and [target] on [accountId], and
/// nowhere else. [links] follows the bank references.
Future<void> applySharedState(
  Ref ref,
  String accountId,
  SharedState target,
  BankLinks links,
) async {
  final books = await _read(ref, accountId);
  final current = _project(books, accountId, links);
  final entries = ref.read(transactionRepositoryProvider);
  final payments = ref.read(scheduledPaymentRepositoryProvider);
  await _applyAccount(ref, books.accounts[accountId]!, target[accountKey]);

  for (final key in current.keys) {
    if (key == accountKey || target.containsKey(key)) continue;
    final id = recordIdOf(key);
    if (key.startsWith(operationPrefix)) {
      await entries.delete(id);
      books.operations.remove(id);
      links.remove(id);
    } else {
      await payments.delete(id);
    }
  }

  for (final e in target.entries) {
    final key = e.key;
    if (key == accountKey || sameRecord(current[key], e.value)) continue;
    final id = recordIdOf(key);
    if (key.startsWith(paymentPrefix)) {
      await payments.upsert(
        _toPayment(id, e.value, current[key], books.payments[id], accountId),
      );
      continue;
    }
    final local = books.operations[id];
    final t = await _toOperation(
      ref,
      books,
      id,
      e.value,
      current[key],
      local,
      accountId,
      links,
    );
    await (local == null ? entries.add(t) : entries.update(t));
    books.operations[id] = t;
  }
}

Future<void> _applyAccount(Ref ref, Account a, Rec? target) async {
  if (target == null || sameRecord(_account(a), target)) return;
  final joint = jointPeopleOf(a);
  final people = [
    for (final p in joint.people)
      Person(id: p.id, name: target['$personPrefix${p.id}'] as String? ?? ''),
  ];
  final budget = target['monthlyBudget'] as int?;
  final updated = withJointPeople(a, (people: people, me: joint.me));
  await ref
      .read(accountRepositoryProvider)
      .update(
        Account(
          id: a.id,
          name: target['name']! as String,
          shortName: a.shortName,
          number: a.number,
          kind: AccountKind.joint,
          colorRef: a.colorRef,
          openingBalance: Money(target['openingBalance']! as int),
          bankAccountUid: a.bankAccountUid,
          monthlyBudget: budget == null ? null : Money(budget),
          people: updated.people,
          myPersonId: updated.myPersonId,
        ),
      );
}

/// The operation [target] as written here: only the fields that moved replace
/// the local ones.
Future<Transaction> _toOperation(
  Ref ref,
  _Books books,
  String id,
  Rec target,
  Rec? current,
  Transaction? local,
  String accountId,
  BankLinks links,
) async {
  T field<T>(String name, T? Function(Transaction) keep, T Function() read) =>
      local != null && sameValue(current![name], target[name])
      ? keep(local) as T
      : read();

  final bank = target['bank'] as Map<String, Object?>?;
  var reference = local?.bankReference;
  if (local == null || !sameValue(current!['bank'], bank)) {
    links.remove(id);
    reference = null;
    if (bank != null) {
      final claimed = {
        for (final t in books.operations.values)
          if (t.accountId == accountId && t.id != id) t.bankReference,
      };
      var line = books.lines[bank['ref']];
      if (line == null ||
          line.amount.cents != (bank['amount'] ?? line.amount.cents)) {
        line = books.lines.values
            .where((l) => !claimed.contains(l.reference) && _isLineOf(l, bank))
            .firstOrNull;
      }
      reference = line?.reference ?? bank['ref']! as String;
      links[id] = {'shared': bank, 'local': reference};
      if (line != null) {
        await ref.read(bankSyncRepositoryProvider).settle(line);
      }
    }
  }
  return Transaction(
    id: id,
    accountId: accountId,
    date: field(
      'date',
      (t) => t.date,
      () => parseDay(target['date']! as String),
    ),
    amount: field(
      'amount',
      (t) => t.amount,
      () => Money(target['amount']! as int),
    ),
    categoryId: field(
      'category',
      (t) => t.categoryId,
      () => target['category'] as String?,
    ),
    label: field('label', (t) => t.label, () => target['label']! as String),
    source: field(
      'source',
      (t) => t.source,
      () => TransactionSource.values.byName(target['source']! as String),
    ),
    transferId: field(
      'transfer',
      (t) => t.transferId,
      () => target['transfer'] as String?,
    ),
    scheduledPaymentId: field(
      'scheduled',
      (t) => t.scheduledPaymentId,
      () => target['scheduled'] as String?,
    ),
    bankReference: reference,
    personId: field(
      'person',
      (t) => t.personId,
      () => target['person'] as String?,
    ),
  );
}

ScheduledPayment _toPayment(
  String id,
  Rec target,
  Rec? current,
  ScheduledPayment? local,
  String accountId,
) {
  DateTime? day(Object? v) => v == null ? null : parseDay(v as String);
  final end = target['end']! as Map<String, Object?>;
  final shift = target['shift'] as Map<String, Object?>?;
  var amount = target['amount']! as int;
  // This phone keeps the direction and accounts of its own transfer.
  if (local?.toAccountId != null &&
      local!.kind == ScheduledPaymentKind.transfer) {
    amount = local.amount.cents < 0 ? -amount.abs() : amount.abs();
  }
  return ScheduledPayment(
    id: id,
    accountId: local?.accountId ?? accountId,
    toAccountId: local?.toAccountId,
    amount: Money(amount),
    categoryId: target['category'] as String?,
    label: local != null && current!['label'] == target['label']
        ? local.label
        : target['label']! as String,
    kind: ScheduledPaymentKind.values.byName(target['kind']! as String),
    recurrence: Recurrence(
      start: day(target['start'])!,
      interval: Interval(
        target['every']! as int,
        IntervalUnit.values.byName(target['unit']! as String),
      ),
      end: switch (end['kind']) {
        'until' => RecurrenceEnd.until(day(end['until'])!),
        'count' => RecurrenceEnd.count(end['count']! as int),
        _ => const RecurrenceEnd.never(),
      },
    ),
    materializedThrough: day(target['through']),
    active: target['active']! as bool,
    shift: shift == null
        ? null
        : (from: day(shift['from'])!, to: day(shift['to'])!),
    personId: target['person'] as String?,
  );
}

/// After a bank fetch: an operation received from the other phone takes the
/// reference this phone gives the same transaction, and the lines carried by
/// an operation of the shared account are handled.
Future<void> adoptSharedBankLines(Ref ref) async {
  final repository = ref.read(sharingRepositoryProvider);
  final share = await repository.read();
  if (share == null) return;
  final accountId = share.accountId;
  final links = readLinks(share.data['links']);
  final books = await _read(ref, accountId);
  final entries = ref.read(transactionRepositoryProvider);
  final operations = [
    for (final t in books.operations.values)
      if (t.accountId == accountId) t,
  ];
  final carried = {for (final t in operations) t.bankReference};
  for (final t in operations) {
    final link = links[t.id];
    if (link == null ||
        link['local'] != t.bankReference ||
        books.lines.containsKey(t.bankReference)) {
      continue;
    }
    final shared = link['shared']! as Map<String, Object?>;
    final line = books.lines.values
        .where((l) => !carried.contains(l.reference) && _isLineOf(l, shared))
        .firstOrNull;
    if (line == null) continue;
    carried.add(line.reference);
    links[t.id] = {'shared': shared, 'local': line.reference};
    await entries.update(
      Transaction(
        id: t.id,
        accountId: t.accountId,
        date: t.date,
        amount: t.amount,
        categoryId: t.categoryId,
        label: t.label,
        source: t.source,
        transferId: t.transferId,
        scheduledPaymentId: t.scheduledPaymentId,
        bankReference: line.reference,
        personId: t.personId,
      ),
    );
  }
  final sync = ref.read(bankSyncRepositoryProvider);
  for (final line in books.lines.values) {
    if (carried.contains(line.reference)) await sync.settle(line);
  }
  await repository.write(
    Share(accountId: accountId, data: {...share.data, 'links': links}),
  );
}

BankLinks readLinks(Object? stored) => {
  for (final e in (stored as Map<String, Object?>? ?? const {}).entries)
    e.key: e.value! as Map<String, Object?>,
};
