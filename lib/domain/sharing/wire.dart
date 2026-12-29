/// Reading and writing the messages of the two phones. Everything received is
/// bounded and checked here; a [FormatException] refuses the message.
library;

import 'merge.dart';
import 'shared_state.dart';

const _maxRecords = 50000;
const _maxCategories = 2000;
const _maxAmount = 1000000000000;
const _maxId = 200;
const _maxText = 2000;

/// A category as it travels with the records using it.
class SharedCategory {
  const SharedCategory({
    required this.id,
    this.aliases = const [],
    required this.name,
    required this.type,
    required this.icon,
    this.palette,
    this.argb,
  });

  final String id;

  /// Identifiers the other phone gave to this category.
  final List<String> aliases;
  final String name;
  final String type;
  final String icon;
  final int? palette;
  final int? argb;
}

Never _bad(String what) => throw FormatException('Invalid $what');

Map<String, Object?> readMap(Object? v) =>
    v is Map<String, Object?> ? v : _bad('object');

List<Object?> readList(Object? v, [int max = _maxRecords]) =>
    v is List<Object?> && v.length <= max ? v : _bad('list');

String readId(Object? v) =>
    v is String && v.isNotEmpty && v.length <= _maxId ? v : _bad('identifier');

String _text(Object? v) =>
    v is String && v.length <= _maxText ? v : _bad('text');

int readInt(Object? v, {int min = -_maxAmount, int max = _maxAmount}) =>
    v is int && v >= min && v <= max ? v : _bad('number');

bool _bool(Object? v) => v is bool ? v : _bad('boolean');

T? _optional<T>(Object? v, T Function(Object?) read) =>
    v == null ? null : read(v);

String? readOptionalId(Object? v) => _optional(v, readId);

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String formatDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String s) => DateTime(
  int.parse(s.substring(0, 4)),
  int.parse(s.substring(5, 7)),
  int.parse(s.substring(8, 10)),
);

String _day(Object? v) {
  if (v is! String || !_datePattern.hasMatch(v)) _bad('date');
  final date = parseDay(v);
  if (formatDay(date) != v || date.year < 1900 || date.year > 2200) {
    _bad('date');
  }
  return v;
}

String _oneOf(Object? v, Set<String> values) =>
    v is String && values.contains(v) ? v : _bad('value');

const _sources = {'manual', 'bank', 'matched', 'imported', 'adjustment'};
const _kinds = {'bill', 'income', 'transfer', 'subscription'};
const _units = {'day', 'week', 'month'};

Object? _bank(Object? v) {
  if (v == null) return null;
  final m = readMap(v);
  return <String, Object?>{
    'ref': _text(m['ref']),
    'date': _optional(m['date'], _day),
    'amount': _optional(m['amount'], readInt),
    'raw': _optional(m['raw'], _text),
    'entry': _optional(m['entry'], _bool),
  };
}

Object? _end(Object? v) {
  final m = readMap(v);
  return switch (_oneOf(m['kind'], {'never', 'until', 'count'})) {
    'until' => <String, Object?>{'kind': 'until', 'until': _day(m['until'])},
    'count' => <String, Object?>{
      'kind': 'count',
      'count': readInt(m['count'], min: 1, max: 100000),
    },
    _ => <String, Object?>{'kind': 'never'},
  };
}

Object? _shift(Object? v) {
  if (v == null) return null;
  final m = readMap(v);
  return <String, Object?>{'from': _day(m['from']), 'to': _day(m['to'])};
}

final Map<String, Object? Function(Object?)> _operationFields = {
  'date': _day,
  'amount': readInt,
  'label': _text,
  'person': readOptionalId,
  'category': readOptionalId,
  'source': (v) => _oneOf(v, _sources),
  'scheduled': readOptionalId,
  'transfer': readOptionalId,
  'bank': _bank,
};

final Map<String, Object? Function(Object?)> _paymentFields = {
  'kind': (v) => _oneOf(v, _kinds),
  'amount': readInt,
  'label': _text,
  'person': readOptionalId,
  'category': readOptionalId,
  'start': _day,
  'every': (v) => readInt(v, min: 1, max: 10000),
  'unit': (v) => _oneOf(v, _units),
  'end': _end,
  'active': _bool,
  'through': (v) => _optional(v, _day),
  'shift': _shift,
};

Object? _accountField(String field, Object? v) => switch (field) {
  'name' => _text(v),
  'openingBalance' => readInt(v),
  'monthlyBudget' => _optional(v, readInt),
  _ when field.startsWith(personPrefix) => _text(v),
  _ => _bad('field'),
};

Rec _readRecord(Object? v, Map<String, Object? Function(Object?)> fields) {
  final m = readMap(v);
  return {
    for (final e in fields.entries) e.key: e.value(m[e.key]),
    if (m['side'] != null) sideField: _oneOf(m['side'], {sideOwn, sideFar}),
  };
}

Map<String, Object?> _writeRecord(Rec r) => {
  for (final e in r.entries)
    if (e.key != sideField) e.key: e.value,
  if (r[sideField] != null) 'side': r[sideField],
};

Rec _readAccount(Object? v) {
  final m = readMap(v);
  final people = readList(m['people'], 2);
  if (people.length != 2) _bad('persons');
  final record = <String, Object?>{
    for (final f in ['name', 'openingBalance', 'monthlyBudget'])
      f: _accountField(f, m[f]),
  };
  for (final p in people) {
    final person = readMap(p);
    record['$personPrefix${readId(person['id'])}'] = _text(person['name']);
  }
  if (record.length != 5) _bad('persons');
  return record;
}

Map<String, Object?> _writeAccount(Rec r) => {
  for (final e in r.entries)
    if (!e.key.startsWith(personPrefix)) e.key: e.value,
  'people': [
    for (final e in r.entries)
      if (e.key.startsWith(personPrefix))
        {'id': e.key.substring(personPrefix.length), 'name': e.value},
  ],
};

Map<String, Object?> writeState(SharedState state) {
  final keys = state.keys.toList()..sort();
  List<Map<String, Object?>> section(String prefix) => [
    for (final k in keys)
      if (k.startsWith(prefix))
        {'id': recordIdOf(k), ..._writeRecord(state[k]!)},
  ];
  return {
    if (state[accountKey] != null) 'account': _writeAccount(state[accountKey]!),
    'operations': section(operationPrefix),
    'payments': section(paymentPrefix),
  };
}

SharedState readState(Object? v) {
  final m = readMap(v);
  final state = <String, Rec>{};
  if (m['account'] != null) state[accountKey] = _readAccount(m['account']);
  void section(
    String name,
    String prefix,
    Map<String, Object? Function(Object?)> fields,
  ) {
    for (final item in readList(m[name])) {
      final key = '$prefix${readId(readMap(item)['id'])}';
      if (state.containsKey(key)) _bad('duplicate');
      state[key] = _readRecord(item, fields);
    }
  }

  section('operations', operationPrefix, _operationFields);
  section('payments', paymentPrefix, _paymentFields);
  return state;
}

List<Object?> writeCategories(Iterable<SharedCategory> categories) => [
  for (final c in categories)
    {
      'id': c.id,
      'aliases': c.aliases,
      'name': c.name,
      'type': c.type,
      'icon': c.icon,
      'palette': c.palette,
      'argb': c.argb,
    },
];

Map<String, SharedCategory> readCategories(Object? v) {
  final result = <String, SharedCategory>{};
  for (final item in readList(v, _maxCategories)) {
    final m = readMap(item);
    final id = readId(m['id']);
    result[id] = SharedCategory(
      id: id,
      aliases: [for (final a in readList(m['aliases'], 100)) readId(a)],
      name: _text(m['name']),
      type: _oneOf(m['type'], {'expense', 'income'}),
      icon: readId(m['icon']),
      palette: _optional(m['palette'], (v) => readInt(v, min: 0, max: 1000)),
      argb: _optional(m['argb'], (v) => readInt(v, min: 0, max: 0xFFFFFFFF)),
    );
  }
  return result;
}

/// Every category identifier [state] uses must come with its category.
void checkCategories(
  SharedState state,
  Map<String, SharedCategory> categories,
) {
  for (final record in state.values) {
    final id = record['category'];
    if (id != null && !categories.containsKey(id)) _bad('category');
  }
}

/// The value of a field of the record [key], or of the record itself.
Object? readValue(String key, String? field, Object? v) {
  final fields = key.startsWith(operationPrefix)
      ? _operationFields
      : _paymentFields;
  if (field == null) {
    return v == null
        ? null
        : key == accountKey
        ? _bad('record')
        : _readRecord(v, fields);
  }
  if (key == accountKey) return _accountField(field, v);
  final read = fields[field];
  return read == null ? _bad('field') : read(v);
}

Map<String, Object?> writeClash(Clash c, {bool withTheirs = false}) => {
  'record': c.record,
  'field': c.field,
  if (c.choice != null)
    'choice': {
      'winner': c.choice!.winner,
      'at': c.choice!.at.toIso8601String(),
    },
  if (withTheirs)
    'theirs': c.field == null && c.theirs != null
        ? _writeRecord(c.theirs! as Rec)
        : c.theirs,
};

Clash readClash(Object? v) {
  final m = readMap(v);
  final record = readId(m['record']);
  if (record != accountKey &&
      !record.startsWith(operationPrefix) &&
      !record.startsWith(paymentPrefix)) {
    _bad('record');
  }
  final field = readOptionalId(m['field']);
  final raw = m['choice'];
  Choice? choice;
  if (raw != null) {
    final c = readMap(raw);
    choice = (
      winner: _oneOf(c['winner'], {hostRole, guestRole}),
      at: DateTime.tryParse(_text(c['at'])) ?? _bad('date'),
    );
  }
  return Clash(
    record,
    field,
    choice: choice,
    theirs: m.containsKey('theirs')
        ? readValue(record, field, m['theirs'])
        : null,
  );
}

List<Clash> readClashes(Object? v) => [
  for (final item in readList(v)) readClash(item),
];
