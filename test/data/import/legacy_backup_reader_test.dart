import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:budget/data/import/legacy_backup_reader.dart';
import 'package:budget/domain/import/legacy_backup.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _sample() =>
    File('test/fixtures/legacy/sample.mmbackup').readAsBytesSync();

/// The zip part of the sample, without the 8-byte header.
List<int> _zipOnly() => _sample().sublist(8);

Archive _archive() => ZipDecoder().decodeBytes(_zipOnly());

List<int> _zip(Map<String, List<int>> files) {
  final archive = Archive();
  files.forEach(
    (name, data) => archive.add(ArchiveFile(name, data.length, data)),
  );
  return ZipEncoder().encode(archive);
}

List<int> _sampleFile(String name) =>
    _archive().findFile(name)!.content as List<int>;

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('legacy_reader_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<LegacyBackup> read(List<int> bytes) =>
      Future.value(readLegacyBackup(bytes, tempDirectory: tmp));

  group('readLegacyBackup on sample.mmbackup', () {
    late LegacyBackup backup;

    setUp(() async => backup = await read(_sample()));

    test('reads the live accounts, ignoring the removed one', () {
      expect(backup.accounts.map((a) => a.uid).toSet(), {
        'main',
        'acc-savings',
        'acc-old',
      });
    });

    test('names the empty-titled main account Principal', () {
      final main = backup.accounts.firstWhere((a) => a.uid == 'main');
      expect(main.name, 'Principal');
      final savings = backup.accounts.firstWhere((a) => a.uid == 'acc-savings');
      expect(savings.name, 'Livret Test');
    });

    test('reads balance, color, savings flag and activity of accounts', () {
      final main = backup.accounts.firstWhere((a) => a.uid == 'main');
      expect(main.balance, 123456);
      expect(main.colorArgb, 0xFF2196F3);
      expect(main.isSavings, isFalse);
      expect(main.isActive, isTrue);
      final savings = backup.accounts.firstWhere((a) => a.uid == 'acc-savings');
      expect(savings.balance, 15000);
      expect(savings.isSavings, isTrue);
      final old = backup.accounts.firstWhere((a) => a.uid == 'acc-old');
      expect(old.isActive, isFalse);
      expect(old.balance, 0);
    });

    test('reads the live categories with type, color and monthly limit', () {
      expect(backup.categories.map((c) => c.uid).toSet(), {
        'cat-food',
        'cat-move',
        'cat-pay',
      });
      final food = backup.categories.firstWhere((c) => c.uid == 'cat-food');
      expect(food.name, 'Nourriture');
      expect(food.isIncome, isFalse);
      expect(food.icon, 'products');
      expect(food.colorArgb, 0xFFF44336);
      expect(food.monthlyLimit, 25000);
      final move = backup.categories.firstWhere((c) => c.uid == 'cat-move');
      expect(move.monthlyLimit, isNull);
      final pay = backup.categories.firstWhere((c) => c.uid == 'cat-pay');
      expect(pay.isIncome, isTrue);
    });

    test('reads 5 entries: removed row and USD row are left out', () {
      expect(backup.entries, hasLength(5));
      expect(backup.entries.map((e) => e.id).toSet(), {
        for (final n in [1, 2, 3, 4, 5]) 'imp-mm-t$n',
      });
    });

    test('signs amounts from the type and parses the date', () {
      final t1 = backup.entries.firstWhere((e) => e.id == 'imp-mm-t1');
      expect(t1.amount, -1250);
      expect(t1.date, DateTime(2026, 11, 3));
      expect(t1.comment, 'Marche');
      final t3 = backup.entries.firstWhere((e) => e.id == 'imp-mm-t3');
      expect(t3.amount, 200000);
    });

    test('resolves account and category through live links only', () {
      final t1 = backup.entries.firstWhere((e) => e.id == 'imp-mm-t1');
      expect(t1.accountUid, 'main');
      expect(t1.categoryUid, 'cat-food');
      final t4 = backup.entries.firstWhere((e) => e.id == 'imp-mm-t4');
      expect(t4.accountUid, 'acc-savings');
    });

    test('an operation whose only category link is removed has none', () {
      final t5 = backup.entries.firstWhere((e) => e.id == 'imp-mm-t5');
      expect(t5.categoryUid, isNull);
      expect(t5.accountUid, 'main');
    });

    test('reads 2 transfers, the removed one is ignored', () {
      expect(backup.transfers.map((t) => t.id).toSet(), {
        'imp-mm-tr1',
        'imp-mm-tr2',
      });
      final tr2 = backup.transfers.firstWhere((t) => t.id == 'imp-mm-tr2');
      expect(tr2.fromAccountUid, 'main');
      expect(tr2.toAccountUid, 'acc-savings');
      expect(tr2.fromAmount, 5000);
      expect(tr2.toAmount, 5000);
      expect(tr2.date, DateTime(2026, 11, 20));
    });

    test('a transfer with a null toAmount has the same amount both sides', () {
      final tr1 = backup.transfers.firstWhere((t) => t.id == 'imp-mm-tr1');
      expect(tr1.fromAmount, 10000);
      expect(tr1.toAmount, 10000);
      expect(tr1.comment, 'Epargne');
    });

    test('lists the USD operation in the errors with its reference', () {
      expect(backup.errors, hasLength(1));
      expect(backup.errors.single.ref, 'transaction:t6');
      expect(backup.errors.single.reason, isNotEmpty);
    });

    test('reads regular payments only, not simple reminders or removed', () {
      expect(backup.scheduled.map((s) => s.id).toSet(), {
        'imp-mm-r1',
        'imp-mm-r2',
      });
    });

    test('maps a monthly expense payment', () {
      final r1 = backup.scheduled.firstWhere((s) => s.id == 'imp-mm-r1');
      expect(r1.label, 'Loyer test');
      expect(r1.amount, -65000);
      expect(r1.period, LegacyPeriod.month);
      expect(r1.start, DateTime(2026, 1, 5));
      expect(r1.end, isNull);
      expect(r1.enabled, isTrue);
      expect(r1.accountUid, 'main');
      expect(r1.categoryUid, 'cat-move');
    });

    test('falls back to the title, signs income, keeps end and enabled', () {
      final r2 = backup.scheduled.firstWhere((s) => s.id == 'imp-mm-r2');
      expect(r2.label, 'Prime');
      expect(r2.amount, 12000);
      expect(r2.period, LegacyPeriod.quarter);
      expect(r2.end, DateTime(2027, 12, 31));
      expect(r2.enabled, isFalse);
      expect(r2.accountUid, 'acc-savings');
      expect(r2.categoryUid, 'cat-pay');
    });
  });

  group('other containers', () {
    test('reads the same zip without the header', () async {
      final backup = await read(_zipOnly());
      expect(backup.accounts, hasLength(3));
      expect(backup.entries, hasLength(5));
      expect(backup.transfers, hasLength(2));
      expect(backup.scheduled, hasLength(2));
    });
  });

  group('errors', () {
    test('a text file is not a backup', () {
      expect(
        () => readLegacyBackup(utf8.encode('hello'), tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });

    test('empty bytes are not a backup', () {
      expect(
        () => readLegacyBackup(const [], tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });

    test('a zip without MyFinance.db is not a backup', () {
      final bytes = _zip({'backup_meta': utf8.encode('{"version":1}')});
      expect(
        () => readLegacyBackup(bytes, tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });

    test('a zip without backup_meta is not a backup', () {
      final bytes = _zip({'MyFinance.db': _sampleFile('MyFinance.db')});
      expect(
        () => readLegacyBackup(bytes, tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });

    test('an unknown version is refused', () {
      final bytes = _zip({
        'backup_meta': utf8.encode('{"version":2,"hash":"x"}'),
        'MyFinance.db': _sampleFile('MyFinance.db'),
      });
      expect(
        () => readLegacyBackup(bytes, tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });

    test('a database that is not SQLite is refused', () {
      final bytes = _zip({
        'backup_meta': utf8.encode('{"version":1,"hash":"x"}'),
        'MyFinance.db': utf8.encode('this is not a database at all'),
      });
      expect(
        () => readLegacyBackup(bytes, tempDirectory: tmp),
        throwsA(isA<LegacyBackupFormatError>()),
      );
    });
  });

  group('temporary files', () {
    test('none remain after a successful read', () async {
      await read(_sample());
      expect(tmp.listSync(), isEmpty);
    });

    test('none remain after a failed read', () {
      final bad = _zip({
        'backup_meta': utf8.encode('{"version":1,"hash":"x"}'),
        'MyFinance.db': utf8.encode('this is not a database at all'),
      });
      final wrongVersion = _zip({
        'backup_meta': utf8.encode('{"version":2,"hash":"x"}'),
        'MyFinance.db': _sampleFile('MyFinance.db'),
      });
      for (final bytes in [bad, wrongVersion, utf8.encode('text')]) {
        expect(
          () => readLegacyBackup(bytes, tempDirectory: tmp),
          throwsA(isA<LegacyBackupFormatError>()),
        );
      }
      expect(tmp.listSync(), isEmpty);
    });
  });
}
