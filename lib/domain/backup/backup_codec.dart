import 'dart:convert';

import '../budget_error.dart';

/// Everything the backup file holds, each section already in its JSON shape
/// (ADR 0007, version 1).
class BackupData {
  const BackupData({
    required this.exportedAt,
    required this.app,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.scheduledPayments,
    required this.annualHabits,
    required this.settings,
    required this.learnedRules,
    required this.bankTransactions,
    required this.reconciliationItems,
    required this.syncState,
  });

  /// ISO 8601 with its UTC offset.
  final String exportedAt;
  final String app;
  final List<Map<String, Object?>> accounts;
  final List<Map<String, Object?>> categories;
  final List<Map<String, Object?>> transactions;
  final List<Map<String, Object?>> scheduledPayments;
  final List<Map<String, Object?>> annualHabits;
  final Map<String, String> settings;
  final List<Map<String, Object?>> learnedRules;
  final List<Map<String, Object?>> bankTransactions;
  final List<Map<String, Object?>> reconciliationItems;
  final Map<String, String> syncState;
}

/// Writes [BackupData] as the indented JSON of ADR 0007.
abstract final class BackupCodec {
  static const format = 'budget-backup';
  static const version = 1;

  static String encode(BackupData data) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': format,
        'version': version,
        'exportedAt': data.exportedAt,
        'app': data.app,
        'accounts': data.accounts,
        'categories': data.categories,
        'transactions': data.transactions,
        'scheduledPayments': data.scheduledPayments,
        'annualHabits': data.annualHabits,
        'settings': data.settings,
        'learnedRules': data.learnedRules,
        'bankTransactions': data.bankTransactions,
        'reconciliationItems': data.reconciliationItems,
        'syncState': data.syncState,
      });

  /// Reads and validates a backup file; throws [BackupError] with a readable
  /// message and touches nothing.
  static BackupData decode(String text) {
    final Object? root;
    try {
      root = jsonDecode(text);
    } on FormatException {
      throw const NotABackup();
    }
    if (root is! Map<String, Object?> || root['format'] != format) {
      throw const NotABackup();
    }
    final v = root['version'];
    if (v is! int || v < 1) {
      throw const UnreadableVersion();
    }
    if (v > version) {
      throw const NewerVersion();
    }
    // Versions before the current one would be migrated here, in memory.

    final data = BackupData(
      exportedAt: _string(root, 'exportedAt', 'fichier'),
      app: _string(root, 'app', 'fichier'),
      accounts: _list(root, 'accounts', [
        ('id', _Type.string),
        ('name', _Type.string),
        ('shortName', _Type.string),
        ('number', _Type.string),
        ('kind', _Type.string),
        ('color', _Type.color),
        ('openingBalanceCents', _Type.integer),
        ('bankAccountUid', _Type.stringOrNull),
        ('monthlyBudgetCents', _Type.integerOrNull),
        ('people', _Type.peopleOrNull),
        ('myPersonId', _Type.stringOrNull),
      ]),
      categories: _list(root, 'categories', [
        ('id', _Type.string),
        ('type', _Type.string),
        ('name', _Type.string),
        ('icon', _Type.string),
        ('color', _Type.color),
        ('monthlyBudgetCents', _Type.integerOrNull),
        ('archived', _Type.boolean),
      ]),
      transactions: _list(root, 'transactions', [
        ('id', _Type.string),
        ('accountId', _Type.string),
        ('date', _Type.day),
        ('amountCents', _Type.integer),
        ('categoryId', _Type.stringOrNull),
        ('label', _Type.string),
        ('source', _Type.string),
        ('transferId', _Type.stringOrNull),
        ('scheduledPaymentId', _Type.stringOrNull),
        ('bankReference', _Type.stringOrNull),
        ('personId', _Type.stringOrNull),
      ]),
      scheduledPayments: _list(root, 'scheduledPayments', [
        ('id', _Type.string),
        ('accountId', _Type.string),
        ('amountCents', _Type.integer),
        ('categoryId', _Type.stringOrNull),
        ('label', _Type.string),
        ('kind', _Type.string),
        ('recurrence', _Type.recurrence),
        ('toAccountId', _Type.stringOrNull),
        ('materializedThrough', _Type.dayOrNull),
        ('active', _Type.booleanOrNull),
        ('shiftFrom', _Type.dayOrNull),
        ('shiftTo', _Type.dayOrNull),
        ('personId', _Type.stringOrNull),
      ]),
      annualHabits: _list(root, 'annualHabits', [
        ('key', _Type.string),
        ('state', _Type.stringOrNull),
        ('enabled', _Type.booleanOrNull),
      ]),
      settings: _strings(root, 'settings'),
      learnedRules: _list(root, 'learnedRules', [
        ('pattern', _Type.string),
        ('categoryId', _Type.string),
      ]),
      bankTransactions: _list(root, 'bankTransactions', [
        ('id', _Type.string),
        ('accountId', _Type.string),
        ('reference', _Type.string),
        ('bookingDate', _Type.day),
        ('amountCents', _Type.integer),
        ('rawLabel', _Type.string),
        ('status', _Type.string),
        ('isEntryReference', _Type.booleanOrNull),
      ]),
      reconciliationItems: _list(root, 'reconciliationItems', [
        ('key', _Type.string),
        ('kind', _Type.string),
        ('bankId', _Type.stringOrNull),
        ('candidateIds', _Type.stringsOrNull),
        ('status', _Type.string),
        ('decision', _Type.stringOrNull),
      ]),
      syncState: _strings(root, 'syncState'),
    );
    _checkReferences(data);
    return data;
  }

  /// Parses an `AAAA-MM-JJ` day (already validated by [decode]).
  static DateTime parseDay(String s) {
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(s);
    if (m != null) {
      final y = int.parse(m[1]!);
      final mo = int.parse(m[2]!);
      final d = int.parse(m[3]!);
      final date = DateTime(y, mo, d);
      if (date.year == y && date.month == mo && date.day == d) return date;
    }
    throw InvalidDate(s);
  }

  static String _string(Map<String, Object?> o, String key, String where) {
    final v = o[key];
    if (v is! String) {
      throw InvalidField(where, null, key);
    }
    return v;
  }

  static Map<String, String> _strings(Map<String, Object?> root, String key) {
    final v = root[key];
    if (v is! Map<String, Object?> || v.values.any((e) => e is! String)) {
      throw InvalidField(key, null, key);
    }
    return {for (final e in v.entries) e.key: e.value! as String};
  }

  static List<Map<String, Object?>> _list(
    Map<String, Object?> root,
    String section,
    List<(String, _Type)> fields,
  ) {
    final v = root[section];
    if (v is! List<Object?>) throw InvalidField(section, null, section);
    final out = <Map<String, Object?>>[];
    for (final (i, e) in v.indexed) {
      if (e is! Map<String, Object?>) {
        throw InvalidField(section, i + 1, section);
      }
      for (final (name, type) in fields) {
        if (!type.accepts(e[name])) {
          throw InvalidField(section, i + 1, name);
        }
      }
      out.add(e);
    }
    return out;
  }

  static void _checkReferences(BackupData d) {
    Set<String> ids(List<Map<String, Object?>> rows, String key, String what) {
      final seen = <String>{};
      for (final r in rows) {
        if (!seen.add(r[key]! as String)) {
          throw DuplicateId(what, r[key]! as String);
        }
      }
      return seen;
    }

    final accounts = ids(d.accounts, 'id', 'accounts');
    final categories = ids(d.categories, 'id', 'categories');
    ids(d.transactions, 'id', 'transactions');
    ids(d.scheduledPayments, 'id', 'scheduledPayments');
    ids(d.bankTransactions, 'id', 'bankTransactions');
    ids(d.reconciliationItems, 'key', 'reconciliationItems');
    ids(d.annualHabits, 'key', 'annualHabits');
    ids(d.learnedRules, 'pattern', 'learnedRules');

    void need(Set<String> known, Object? id, BackupEntity what) {
      if (id != null && !known.contains(id)) {
        throw MissingReference(what, id as String);
      }
    }

    for (final t in d.transactions) {
      need(accounts, t['accountId'], BackupEntity.account);
      need(categories, t['categoryId'], BackupEntity.category);
    }
    final legs = <String, int>{};
    for (final t in d.transactions) {
      final id = t['transferId'];
      if (id != null) {
        legs.update(id as String, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    // One movement only when the other account is on the other phone of a
    // shared account, whatever the account became since.
    for (final e in legs.entries) {
      if (e.value > 2) throw IncompleteTransfer(e.key);
    }
    for (final p in d.scheduledPayments) {
      need(accounts, p['accountId'], BackupEntity.account);
      need(accounts, p['toAccountId'], BackupEntity.account);
      need(categories, p['categoryId'], BackupEntity.category);
    }
    for (final b in d.bankTransactions) {
      need(accounts, b['accountId'], BackupEntity.account);
    }
    for (final r in d.learnedRules) {
      need(categories, r['categoryId'], BackupEntity.category);
    }
  }
}

enum _Type {
  string,
  stringOrNull,
  integer,
  integerOrNull,
  boolean,
  booleanOrNull,
  day,
  dayOrNull,
  stringsOrNull,
  peopleOrNull,
  color,
  recurrence;

  bool accepts(Object? v) {
    switch (this) {
      case string:
        return v is String;
      case stringOrNull:
        return v == null || v is String;
      case integer:
        return v is int;
      case integerOrNull:
        return v == null || v is int;
      case boolean:
        return v is bool;
      case booleanOrNull:
        return v == null || v is bool;
      case day:
        return v is String && _isDay(v);
      case dayOrNull:
        return v == null || (v is String && _isDay(v));
      case stringsOrNull:
        return v == null || (v is List<Object?> && v.every((e) => e is String));
      case peopleOrNull:
        return v == null ||
            (v is List<Object?> &&
                v.every(
                  (e) =>
                      e is Map<String, Object?> &&
                      e['id'] is String &&
                      e['name'] is String,
                ));
      case color:
        return v is Map<String, Object?> &&
            (v['argb'] is int || v['palette'] is int);
      case recurrence:
        if (v is! Map<String, Object?>) return false;
        final end = v['end'];
        if (end is! Map<String, Object?>) return false;
        final endOk = switch (end['kind']) {
          'never' => true,
          'until' => end['date'] is String && _isDay(end['date']! as String),
          'count' => end['count'] is int,
          _ => false,
        };
        final n = v['every'];
        return endOk &&
            v['start'] is String &&
            _isDay(v['start']! as String) &&
            n is int &&
            n >= 1 &&
            const {'day', 'week', 'month'}.contains(v['unit']);
    }
  }

  static bool _isDay(String s) {
    try {
      BackupCodec.parseDay(s);
      return true;
    } on BackupError {
      return false;
    }
  }
}
