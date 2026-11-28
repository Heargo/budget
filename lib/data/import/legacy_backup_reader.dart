import 'dart:convert';
import 'dart:io';

import 'package:budget/domain/import/import_format.dart';
import 'package:budget/domain/import/legacy_backup.dart';
import 'package:budget/domain/import/spreadsheet_parser.dart';
import 'package:sqlite3/sqlite3.dart';

const _eur = 'EUR';

LegacyBackup readLegacyBackup(List<int> bytes, {Directory? tempDirectory}) {
  final archive = decodeZipFromSignature(bytes);
  if (archive == null) {
    throw const LegacyBackupFormatError('not a zip archive');
  }
  final dbFile = archive.findFile('MyFinance.db');
  if (dbFile == null) throw const LegacyBackupFormatError('no MyFinance.db');
  final metaFile = archive.findFile('backup_meta');
  if (metaFile == null) throw const LegacyBackupFormatError('no backup_meta');
  try {
    final meta = jsonDecode(utf8.decode(metaFile.content as List<int>));
    if (meta is! Map || meta['version'] != 1) {
      throw const LegacyBackupFormatError('unknown version');
    }
  } on LegacyBackupFormatError {
    rethrow;
  } catch (_) {
    throw const LegacyBackupFormatError('unreadable backup_meta');
  }

  final dir = tempDirectory ?? Directory.systemTemp;
  final work = dir.createTempSync('legacy_backup');
  try {
    final file = File('${work.path}/MyFinance.db')
      ..writeAsBytesSync(dbFile.content as List<int>);
    Database? db;
    try {
      db = sqlite3.open(file.path, mode: OpenMode.readOnly);
      return _read(db);
    } on SqliteException {
      throw const LegacyBackupFormatError('unreadable database');
    } finally {
      db?.close();
    }
  } finally {
    work.deleteSync(recursive: true);
  }
}

bool _flag(Object? v) => v == 1;

DateTime _date(Object? v) {
  final p = (v as String).split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

LegacyBackup _read(Database db) {
  // Live links: entity uid -> (other type -> other uid).
  final links = <String, Map<String, String>>{};
  for (final r in db.select(
    'SELECT entityType, entityUid, otherType, otherUid FROM sync_link '
    'WHERE isRemoved = 0',
  )) {
    links.putIfAbsent(
      '${r['entityType']}:${r['entityUid']}',
      () => {},
    )[r['otherType'] as String] = r['otherUid'] as String;
  }
  Map<String, String> linksOf(String type, String uid) =>
      links['$type:$uid'] ?? const {};

  final balances = {
    for (final r in db.select('SELECT uid, value FROM account_balance'))
      r['uid'] as String: r['value'] as int,
  };

  final accounts = [
    for (final r in db.select(
      'SELECT * FROM account WHERE isRemoved = 0 ORDER BY position',
    ))
      LegacyAccount(
        uid: r['uid'] as String,
        name: r['uid'] == 'main' && ((r['title'] as String?) ?? '').isEmpty
            ? 'Principal'
            : (r['title'] as String?) ?? '',
        colorArgb: r['color'] as int,
        balance: balances[r['uid']] ?? 0,
        isSavings: r['icon'] == 'piggy_bank',
        isActive: _flag(r['isActive']),
        isArchived: _flag(r['isArchived']),
        icon: (r['icon'] as String?) ?? '',
      ),
  ];

  final categories = [
    for (final r in db.select(
      'SELECT * FROM category WHERE isRemoved = 0 ORDER BY position',
    ))
      LegacyCategory(
        uid: r['uid'] as String,
        name: (r['title'] as String?) ?? '',
        isIncome: r['type'] == 'Income',
        icon: (r['icon'] as String?) ?? '',
        colorArgb: r['color'] as int,
        monthlyLimit: ((r['limitAmount'] as int?) ?? 0) == 0
            ? null
            : r['limitAmount'] as int,
        isArchived: _flag(r['isArchived']),
      ),
  ];
  final categoryUids = {for (final c in categories) c.uid};
  final accountUids = {for (final a in accounts) a.uid};
  String? liveCategory(String? uid) => categoryUids.contains(uid) ? uid : null;

  final errors = <ImportRowError>[];
  final entries = <LegacyEntry>[];
  for (final r in db.select(
    'SELECT * FROM "transaction" WHERE isRemoved = 0 ORDER BY date, uid',
  )) {
    final uid = r['uid'] as String;
    if (r['accountCurrencyCode'] != _eur) {
      errors.add(
        ImportRowError(
          'transaction:$uid',
          'unsupported currency ${r['accountCurrencyCode']}',
        ),
      );
      continue;
    }
    final l = linksOf('Transaction', uid);
    final account = l['Account'];
    if (account == null || !accountUids.contains(account)) {
      errors.add(ImportRowError('transaction:$uid', 'no account'));
      continue;
    }
    final cents = r['amountInAccountCurrency'] as int;
    entries.add(
      LegacyEntry(
        id: 'imp-mm-$uid',
        date: _date(r['date']),
        accountUid: account,
        categoryUid: liveCategory(l['Category']),
        amount: r['type'] == 'Income' ? cents : -cents,
        comment: (r['comment'] as String?) ?? '',
      ),
    );
  }

  final transfers = <LegacyTransfer>[];
  for (final r in db.select(
    'SELECT * FROM transfer WHERE isRemoved = 0 ORDER BY date, uid',
  )) {
    final uid = r['uid'] as String;
    if (r['fromCurrencyCode'] != _eur ||
        (r['toCurrencyCode'] ?? r['fromCurrencyCode']) != _eur) {
      errors.add(ImportRowError('transfer:$uid', 'unsupported currency'));
      continue;
    }
    final l = linksOf('Transfer', uid);
    final from = l['FromAccount'];
    final to = l['ToAccount'];
    if (from == null || to == null) {
      errors.add(ImportRowError('transfer:$uid', 'missing account'));
      continue;
    }
    final fromAmount = r['fromAmount'] as int;
    transfers.add(
      LegacyTransfer(
        id: 'imp-mm-$uid',
        date: _date(r['date']),
        fromAccountUid: from,
        toAccountUid: to,
        fromAmount: fromAmount,
        toAmount: (r['toAmount'] as int?) ?? fromAmount,
        comment: (r['comment'] as String?) ?? '',
      ),
    );
  }

  final scheduled = <LegacyScheduled>[];
  for (final r in db.select(
    "SELECT * FROM reminding WHERE isRemoved = 0 "
    "AND remindingType = 'regularPayments' ORDER BY startDate, uid",
  )) {
    final uid = r['uid'] as String;
    final period = switch (r['period']) {
      'Day' => LegacyPeriod.day,
      'Week' => LegacyPeriod.week,
      'Month' => LegacyPeriod.month,
      'Quarter' => LegacyPeriod.quarter,
      'Year' => LegacyPeriod.year,
      _ => null,
    };
    if (period == null) {
      errors.add(ImportRowError('reminding:$uid', 'unknown period'));
      continue;
    }
    final text = (r['text'] as String?) ?? '';
    final cents = r['amount'] as int;
    final l = linksOf('Reminding', uid);
    final end = r['endDate'] as String?;
    scheduled.add(
      LegacyScheduled(
        id: 'imp-mm-$uid',
        label: text.isNotEmpty ? text : (r['title'] as String?) ?? '',
        amount: r['transactionType'] == 'Income' ? cents : -cents,
        period: period,
        start: _date(r['startDate']),
        end: end == null || end.isEmpty ? null : _date(end),
        enabled: _flag(r['enabled']),
        accountUid: l['Account'],
        categoryUid: liveCategory(l['Category']),
      ),
    );
  }

  return LegacyBackup(
    accounts: accounts,
    categories: categories,
    entries: entries,
    transfers: transfers,
    scheduled: scheduled,
    errors: errors,
  );
}
