import 'package:budget/domain/backup/auto_backup.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 11, 27, 10);

void main() {
  group('isAutoBackupDue', () {
    test('off: never due, even when nothing was ever saved', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.off,
          lastSuccess: null,
          today: _today,
        ),
        isFalse,
      );
    });

    test('daily and never saved: due', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.daily,
          lastSuccess: null,
          today: _today,
        ),
        isTrue,
      );
    });

    test('daily, last success yesterday at 23:59: due today', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.daily,
          lastSuccess: DateTime(2026, 11, 26, 23, 59),
          today: _today,
        ),
        isTrue,
      );
    });

    test('daily, last success today at 00:01: not due', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.daily,
          lastSuccess: DateTime(2026, 11, 27, 0, 1),
          today: _today,
        ),
        isFalse,
      );
    });

    test('weekly and never saved: due', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.weekly,
          lastSuccess: null,
          today: _today,
        ),
        isTrue,
      );
    });

    test('weekly, last success 7 days ago (20 Nov): due', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.weekly,
          lastSuccess: DateTime(2026, 11, 20, 18),
          today: _today,
        ),
        isTrue,
      );
    });

    test('weekly, last success 6 days ago (21 Nov): not due', () {
      expect(
        isAutoBackupDue(
          frequency: AutoBackupFrequency.weekly,
          lastSuccess: DateTime(2026, 11, 21, 8),
          today: _today,
        ),
        isFalse,
      );
    });
  });

  group('autoBackupFileName', () {
    test('is budget-auto-AAAA-MM-JJ.json', () {
      expect(
        autoBackupFileName(DateTime(2026, 11, 5, 23, 59)),
        'budget-auto-2026-11-05.json',
      );
    });
  });

  group('backupFilesToDelete', () {
    test('12 automatic backups: the 2 oldest go, manual export and notes '
        'stay', () {
      final auto = [
        for (var d = 1; d <= 12; d++)
          'budget-auto-2026-11-${d.toString().padLeft(2, '0')}.json',
      ];
      final names = ['notes.txt', 'budget-2026-11-27.json', ...auto.reversed];

      expect(
        backupFilesToDelete(names),
        unorderedEquals([
          'budget-auto-2026-11-01.json',
          'budget-auto-2026-11-02.json',
        ]),
      );
    });

    test('10 automatic backups: nothing to delete', () {
      final names = [
        for (var d = 1; d <= 10; d++)
          'budget-auto-2026-11-${d.toString().padLeft(2, '0')}.json',
      ];

      expect(backupFilesToDelete(names), isEmpty);
    });

    test('only the exact budget-auto-AAAA-MM-JJ.json pattern counts', () {
      final names = [
        'budget-auto-latest.json',
        'budget-auto-2026-11-01.json.bak',
        'budget-auto-2026-11-02.txt',
        'budget-2026-11-03.json',
        for (var d = 10; d <= 19; d++) 'budget-auto-2026-11-$d.json',
      ];

      expect(backupFilesToDelete(names), isEmpty);
    });

    test('the number kept is a parameter', () {
      final names = [
        'budget-auto-2026-11-01.json',
        'budget-auto-2026-11-02.json',
        'budget-auto-2026-11-03.json',
      ];

      expect(backupFilesToDelete(names, keep: 1), [
        'budget-auto-2026-11-01.json',
        'budget-auto-2026-11-02.json',
      ]);
    });
  });
}
