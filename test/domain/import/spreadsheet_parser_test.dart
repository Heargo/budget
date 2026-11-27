import 'dart:convert';
import 'dart:io';

import 'package:budget/domain/import/spreadsheet_parser.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _sample() =>
    File('test/fixtures/import/sample.xlsx').readAsBytesSync();

void main() {
  group('parseSpreadsheet on sample.xlsx', () {
    late SpreadsheetImport result;

    setUp(() => result = parseSpreadsheet(_sample()));

    test('finds the rows of each sheet by name, whatever their position', () {
      expect(result.expenses, hasLength(12));
      expect(result.incomes, hasLength(2));
      expect(result.transfers, hasLength(2));
    });

    test('covers the period from the first to the last day', () {
      expect(result.from, DateTime(2026, 11, 1));
      expect(result.to, DateTime(2026, 11, 26));
    });

    test('reads serial 46352 as 2026-11-26 and 6.48 as -648 cents', () {
      final e = result.expenses.firstWhere((e) => e.comment == 'Carrefour');
      expect(e.date, DateTime(2026, 11, 26));
      expect(e.amount, -648);
      expect(e.account, 'Compte courant');
      expect(e.category, 'Courses');
    });

    test('reads 6.48 as +648 cents in an income', () {
      final i = result.incomes.firstWhere((i) => i.category == 'Remboursement');
      expect(i.amount, 648);
      expect(i.account, 'Livret');
      expect(i.date, DateTime(2026, 11, 24));
    });

    test('ignores the time part of the serial date', () {
      final e = result.expenses.firstWhere((e) => e.category == 'Transport');
      expect(e.date, DateTime(2026, 11, 14));
      expect(e.amount, -1250);
    });

    test('trims the comment', () {
      expect(result.expenses.map((e) => e.comment), contains('Carrefour'));
      expect(
        result.expenses.map((e) => e.comment),
        isNot(contains('Carrefour ')),
      );
    });

    test('uses the category name when the comment is empty', () {
      final e = result.expenses.firstWhere((e) => e.category == 'Transport');
      expect(e.comment, 'Transport');
      final i = result.incomes.firstWhere((i) => i.category == 'Remboursement');
      expect(i.comment, 'Remboursement');
    });

    test('reads transfers with both accounts and amount in cents', () {
      final t = result.transfers.firstWhere((t) => t.comment == 'Épargne');
      expect(t.date, DateTime(2026, 11, 9));
      expect(t.from, 'Compte courant');
      expect(t.to, 'Livret');
      expect(t.amount, 15000);
    });

    test('rejects the USD row, listed as Dépenses:7', () {
      expect(
        result.expenses.map((e) => e.category),
        isNot(contains('Loisirs')),
      );
      expect(result.errors, hasLength(1));
      expect(result.errors.single.ref, 'Dépenses:7');
      expect(result.errors.single.reason, isNotEmpty);
    });

    test('lists distinct accounts and categories with their row counts', () {
      expect(
        result.accounts.keys,
        unorderedEquals(['Compte courant', 'Livret', 'Principal']),
      );
      expect(result.categories['Courses'], 6);
      expect(result.categories['Transport'], 2);
      expect(result.categories['Logement'], 1);
      expect(result.categories['Salaire'], 1);
      expect(result.categories['Remboursement'], 1);
      expect(result.categories.containsKey('Loisirs'), isFalse);
    });

    test('gives two identical rows of the same day different ids', () {
      final twins = result.expenses
          .where((e) => e.comment == 'Marché')
          .toList();
      expect(twins, hasLength(2));
      expect(twins[0].id, isNot(twins[1].id));
      expect(twins[0].id, startsWith('imp-'));
    });

    test('gives the same ids when parsing the same file again', () {
      final again = parseSpreadsheet(_sample());
      expect(
        again.expenses.map((e) => e.id).toList(),
        result.expenses.map((e) => e.id).toList(),
      );
      expect(
        again.incomes.map((e) => e.id).toList(),
        result.incomes.map((e) => e.id).toList(),
      );
      expect(
        again.transfers.map((e) => e.id).toList(),
        result.transfers.map((e) => e.id).toList(),
      );
      expect(<String>{
        ...result.expenses.map((e) => e.id),
        ...result.incomes.map((e) => e.id),
        ...result.transfers.map((e) => e.id),
      }, hasLength(16));
    });

    test('accepts an EUR account row whose transaction currency is USD', () {
      final e = result.expenses.firstWhere((e) => e.category == 'Voyage');
      expect(e.amount, -900);
      expect(e.date, DateTime(2026, 11, 10));
      expect(result.errors.map((e) => e.ref), isNot(contains('Dépenses:11')));
    });

    test('labels an empty-comment transfer Virement', () {
      final t = result.transfers.firstWhere((t) => t.amount == 5000);
      expect(t.comment, 'Virement');
    });

    test('rounds decimal amounts to the nearest cent', () {
      final book = result.expenses.firstWhere((e) => e.category == 'Lecture');
      final candy = result.expenses.firstWhere((e) => e.category == 'Divers');
      expect(book.amount, -1999);
      expect(candy.amount, -29);
    });

    test('ignores a fully blank row without reporting an error', () {
      expect(result.errors.map((e) => e.ref), ['Dépenses:7']);
      expect(result.expenses, hasLength(12));
    });

    test('gives every id the form imp- and 16 lowercase hex digits', () {
      final ids = [
        ...result.expenses.map((e) => e.id),
        ...result.incomes.map((e) => e.id),
        ...result.transfers.map((e) => e.id),
      ];
      final format = RegExp(r'^imp-[0-9a-f]{16}$');
      for (final id in ids) {
        expect(id, matches(format));
      }
    });
  });

  group('parseSpreadsheet on invalid input', () {
    test('throws SpreadsheetFormatError on bytes that are not an xlsx', () {
      expect(
        () => parseSpreadsheet(utf8.encode('not a workbook')),
        throwsA(isA<SpreadsheetFormatError>()),
      );
    });

    test('throws SpreadsheetFormatError on an empty file', () {
      expect(
        () => parseSpreadsheet(<int>[]),
        throwsA(isA<SpreadsheetFormatError>()),
      );
    });

    test(
      'throws SpreadsheetFormatError on a valid xlsx without a known sheet',
      () {
        final bytes = File('test/fixtures/import/unknown_sheets.xlsx')
            .readAsBytesSync();
        expect(
          () => parseSpreadsheet(bytes),
          throwsA(isA<SpreadsheetFormatError>()),
        );
      },
    );
  });

  test('keeps the id format and uniqueness on a 290-row workbook', () {
    final big = parseSpreadsheet(
      File('test/fixtures/import/many_rows.xlsx').readAsBytesSync(),
    );
    final ids = [
      ...big.expenses.map((e) => e.id),
      ...big.incomes.map((e) => e.id),
      ...big.transfers.map((e) => e.id),
    ];
    expect(ids.length, greaterThanOrEqualTo(200));
    final format = RegExp(r'^imp-[0-9a-f]{16}$');
    for (final id in ids) {
      expect(id, matches(format));
    }
    expect(ids.toSet(), hasLength(ids.length));
  });
}
