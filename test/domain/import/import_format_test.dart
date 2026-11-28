import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:budget/domain/import/import_format.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _file(String path) => File(path).readAsBytesSync();

void main() {
  test('sample.xlsx is an xlsx', () {
    expect(
      detectImportFormat(_file('test/fixtures/import/sample.xlsx')),
      ImportFormat.xlsx,
    );
  });

  test('sample.mmbackup is a legacy backup', () {
    expect(
      detectImportFormat(_file('test/fixtures/legacy/sample.mmbackup')),
      ImportFormat.legacyBackup,
    );
  });

  test('the same backup without its header is a legacy backup', () {
    final bytes = _file('test/fixtures/legacy/sample.mmbackup').sublist(8);
    expect(detectImportFormat(bytes), ImportFormat.legacyBackup);
  });

  test('a text file is unknown', () {
    expect(
      detectImportFormat(utf8.encode('just some text')),
      ImportFormat.unknown,
    );
  });

  test('empty bytes are unknown', () {
    expect(detectImportFormat(const []), ImportFormat.unknown);
  });

  test('a zip without MyFinance.db and without a workbook is unknown', () {
    final archive = Archive()
      ..add(ArchiveFile('notes.txt', 2, utf8.encode('hi')));
    expect(
      detectImportFormat(ZipEncoder().encode(archive)),
      ImportFormat.unknown,
    );
  });
}
