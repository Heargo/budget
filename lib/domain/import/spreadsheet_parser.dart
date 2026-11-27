import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// The bytes are not a readable workbook, or hold no recognised sheet.
class SpreadsheetFormatError implements Exception {
  const SpreadsheetFormatError(this.message);
  final String message;

  @override
  String toString() => 'SpreadsheetFormatError: $message';
}

/// An expense or an income row. [amount] is signed, in cents.
class ImportedEntry {
  const ImportedEntry({
    required this.id,
    required this.sheet,
    required this.date,
    required this.account,
    required this.category,
    required this.amount,
    required this.comment,
  });

  final String id;
  final String sheet;
  final DateTime date;
  final String account;
  final String category;
  final int amount;
  final String comment;
}

/// A transfer row. [amount] is positive, in cents.
class ImportedTransfer {
  const ImportedTransfer({
    required this.id,
    required this.date,
    required this.from,
    required this.to,
    required this.amount,
    required this.comment,
  });

  final String id;
  final DateTime date;
  final String from;
  final String to;
  final int amount;
  final String comment;
}

class ImportRowError {
  const ImportRowError(this.ref, this.reason);

  /// `sheet:row`, e.g. `Dépenses:7`.
  final String ref;
  final String reason;
}

class SpreadsheetImport {
  const SpreadsheetImport({
    required this.expenses,
    required this.incomes,
    required this.transfers,
    required this.accounts,
    required this.categories,
    required this.from,
    required this.to,
    required this.errors,
  });

  final List<ImportedEntry> expenses;
  final List<ImportedEntry> incomes;
  final List<ImportedTransfer> transfers;
  final Map<String, int> accounts;
  final Map<String, int> categories;
  final DateTime? from;
  final DateTime? to;
  final List<ImportRowError> errors;
}

const _expenses = 'Dépenses';
const _incomes = 'Revenus';
const _transfers = 'Transferts';
const _currency = 'EUR';

SpreadsheetImport parseSpreadsheet(List<int> bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw const SpreadsheetFormatError('not an xlsx file');
  }
  try {
    return _parse(archive);
  } on SpreadsheetFormatError {
    rethrow;
  } catch (_) {
    throw const SpreadsheetFormatError('unreadable workbook');
  }
}

String? _text(Archive archive, String path) {
  final file = archive.findFile(path);
  if (file == null) return null;
  return utf8.decode(file.content as List<int>);
}

SpreadsheetImport _parse(Archive archive) {
  final workbookXml = _text(archive, 'xl/workbook.xml');
  final relsXml = _text(archive, 'xl/_rels/workbook.xml.rels');
  if (workbookXml == null || relsXml == null) {
    throw const SpreadsheetFormatError('not a workbook');
  }
  final targets = <String, String>{
    for (final r in XmlDocument.parse(relsXml).findAllElements('Relationship'))
      r.getAttribute('Id')!: r.getAttribute('Target')!,
  };

  final shared = <String>[];
  final sstXml = _text(archive, 'xl/sharedStrings.xml');
  if (sstXml != null) {
    for (final si in XmlDocument.parse(sstXml).findAllElements('si')) {
      shared.add(si.findAllElements('t').map((t) => t.innerText).join());
    }
  }

  final expenses = <ImportedEntry>[];
  final incomes = <ImportedEntry>[];
  final transfers = <ImportedTransfer>[];
  final errors = <ImportRowError>[];
  var recognised = false;
  final ranks = <String, int>{};

  for (final s in XmlDocument.parse(workbookXml).findAllElements('sheet')) {
    final name = s.getAttribute('name');
    if (name != _expenses && name != _incomes && name != _transfers) continue;
    final target = targets[s.getAttribute('id', namespaceUri: '*')];
    if (target == null) continue;
    final path = target.startsWith('/') ? target.substring(1) : 'xl/$target';
    final xml = _text(archive, path);
    if (xml == null) continue;

    final rows = _readRows(XmlDocument.parse(xml), shared);
    final headerAt = rows.indexWhere((r) => r.values.contains('Date et heure'));
    if (headerAt < 0) continue;
    recognised = true;

    final header = rows[headerAt];
    final col = <String, String>{
      for (final e in header.cells.entries) e.value: e.key,
    };
    final isTransfer = name == _transfers;
    final sheetName = name!;

    for (final row in rows.skip(headerAt + 1)) {
      if (row.values.every((v) => v.trim().isEmpty)) continue;
      final ref = '$sheetName:${row.number}';
      String? get(String h) => col[h] == null ? null : row.cells[col[h]];
      try {
        final date = _date(get('Date et heure'));
        if (isTransfer) {
          final from = _required(get('Sortantes'), 'Sortantes');
          final to = _required(get('Entrantes'), 'Entrantes');
          _checkCurrency(get('Devise sortante'));
          _checkCurrency(get('Devise entrante'));
          final amount = _cents(get('Montant en devise sortante'));
          final comment = _label(get('Commentaire'), 'Virement');
          transfers.add(
            ImportedTransfer(
              id: _id(ranks, [sheetName, date, from, to, amount, comment]),
              date: date,
              from: from,
              to: to,
              amount: amount,
              comment: comment,
            ),
          );
        } else {
          final category = _required(get('Catégorie'), 'Catégorie');
          final account = _required(get('Compte'), 'Compte');
          _checkCurrency(get('Devise du compte'));
          final cents = _cents(get('Montant dans la devise du compte'));
          final amount = name == _expenses ? -cents : cents;
          final comment = _label(get('Commentaire'), category);
          final entry = ImportedEntry(
            id: _id(ranks, [
              sheetName,
              date,
              account,
              category,
              amount,
              comment,
            ]),
            sheet: sheetName,
            date: date,
            account: account,
            category: category,
            amount: amount,
            comment: comment,
          );
          (name == _expenses ? expenses : incomes).add(entry);
        }
      } on _RowError catch (e) {
        errors.add(ImportRowError(ref, e.reason));
      }
    }
  }

  if (!recognised) {
    throw const SpreadsheetFormatError('no recognised sheet');
  }

  final accounts = <String, int>{};
  final categories = <String, int>{};
  for (final e in [...expenses, ...incomes]) {
    accounts.update(e.account, (n) => n + 1, ifAbsent: () => 1);
    categories.update(e.category, (n) => n + 1, ifAbsent: () => 1);
  }
  for (final t in transfers) {
    accounts.update(t.from, (n) => n + 1, ifAbsent: () => 1);
    accounts.update(t.to, (n) => n + 1, ifAbsent: () => 1);
  }

  final dates = [
    ...expenses.map((e) => e.date),
    ...incomes.map((e) => e.date),
    ...transfers.map((t) => t.date),
  ]..sort();

  return SpreadsheetImport(
    expenses: expenses,
    incomes: incomes,
    transfers: transfers,
    accounts: accounts,
    categories: categories,
    from: dates.isEmpty ? null : dates.first,
    to: dates.isEmpty ? null : dates.last,
    errors: errors,
  );
}

class _RowError implements Exception {
  const _RowError(this.reason);
  final String reason;
}

class _Row {
  _Row(this.number, this.cells);
  final int number;

  /// Column letters → cell text.
  final Map<String, String> cells;

  Iterable<String> get values => cells.values;
}

List<_Row> _readRows(XmlDocument sheet, List<String> shared) {
  final rows = <_Row>[];
  var auto = 0;
  for (final r in sheet.findAllElements('row')) {
    auto++;
    final number = int.tryParse(r.getAttribute('r') ?? '') ?? auto;
    final cells = <String, String>{};
    for (final c in r.findElements('c')) {
      final ref = c.getAttribute('r') ?? '';
      final letters = ref.replaceAll(RegExp(r'[0-9]'), '');
      if (letters.isEmpty) continue;
      final type = c.getAttribute('t');
      String? value;
      if (type == 'inlineStr') {
        value = c.findAllElements('t').map((t) => t.innerText).join();
      } else {
        final v = c.getElement('v')?.innerText;
        if (v == null) continue;
        value = type == 's' ? shared[int.parse(v)] : v;
      }
      cells[letters] = value;
    }
    rows.add(_Row(number, cells));
  }
  return rows;
}

DateTime _date(String? raw) {
  final serial = double.tryParse(raw?.trim() ?? '');
  if (serial == null) throw const _RowError('invalid date');
  return DateTime(1899, 12, 30 + serial.floor());
}

String _required(String? raw, String field) {
  final v = raw?.trim() ?? '';
  if (v.isEmpty) throw _RowError('missing $field');
  return v;
}

void _checkCurrency(String? raw) {
  final v = raw?.trim() ?? '';
  if (v.isNotEmpty && v != _currency) {
    throw _RowError('unsupported currency $v');
  }
}

int _cents(String? raw) {
  final v = double.tryParse(raw?.trim() ?? '');
  if (v == null) throw const _RowError('invalid amount');
  final cents = (v * 100).round();
  if (cents <= 0) throw const _RowError('amount must be positive');
  return cents;
}

String _label(String? raw, String fallback) {
  final v = raw?.trim() ?? '';
  return v.isEmpty ? fallback : v;
}

/// `imp-` + FNV-1a 64 bits of the row content and its rank among identical
/// rows. Stable across runs, unlike `hashCode`.
String _id(Map<String, int> ranks, List<Object> parts) {
  final key = parts
      .map((p) => p is DateTime ? p.toIso8601String() : '$p')
      .join('\u0001');
  final rank = ranks.update(key, (n) => n + 1, ifAbsent: () => 0);
  var h = 0xcbf29ce484222325;
  for (final b in utf8.encode('$key\u0001$rank')) {
    h = ((h ^ b) * 0x100000001b3).toUnsigned(64);
  }
  String half(int v) => (v & 0xffffffff).toRadixString(16).padLeft(8, '0');
  return 'imp-${half(h >>> 32)}${half(h)}';
}
