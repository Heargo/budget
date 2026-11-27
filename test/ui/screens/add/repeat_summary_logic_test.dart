import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:budget/l10n/app_localizations_fr.dart';
import 'package:budget/ui/screens/add/repeat_summary_logic.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final l10n = AppLocalizationsFr();
  final today = DateTime(2026, 11, 27);

  Recurrence every(int n, IntervalUnit unit, RecurrenceEnd end) =>
      Recurrence(start: today, interval: Interval(n, unit), end: end);

  String summary(Recurrence r) =>
      repeatSummary(r, today: today, l10n: l10n, locale: 'fr');
  String next(Recurrence r) =>
      nextDatesLine(r, today: today, l10n: l10n, locale: 'fr');

  group('repeatSummary', () {
    test('every 10 days, 3 times', () {
      final r = every(10, IntervalUnit.day, const RecurrenceEnd.count(3));
      expect(
        summary(r),
        'Tous les 10 jours · 3 fois, dernière le 17 déc. 2026',
      );
    });

    test('monthly until a date counts the occurrences', () {
      final r = every(
        1,
        IntervalUnit.month,
        RecurrenceEnd.until(DateTime(2027, 11, 27)),
      );
      expect(summary(r), 'Chaque mois · jusqu\'au 27 nov. 2027 (13 fois)');
    });

    test('every 3 weeks', () {
      final r = every(3, IntervalUnit.week, const RecurrenceEnd.never());
      expect(summary(r), 'Tous les 3 semaines');
    });

    test('every 1 week reads Chaque semaine', () {
      final r = every(1, IntervalUnit.week, const RecurrenceEnd.never());
      expect(summary(r), 'Chaque semaine');
    });

    test('presets use their own wording', () {
      expect(
        summary(every(2, IntervalUnit.week, const RecurrenceEnd.never())),
        'Toutes les 2 semaines',
      );
      expect(
        summary(every(3, IntervalUnit.month, const RecurrenceEnd.never())),
        'Chaque trimestre',
      );
      expect(
        summary(every(6, IntervalUnit.month, const RecurrenceEnd.never())),
        'Chaque semestre',
      );
      expect(
        summary(every(12, IntervalUnit.month, const RecurrenceEnd.never())),
        'Chaque année',
      );
    });

    test('a one-off reads Une seule fois', () {
      final r = RecurrencePreset.once.toRecurrence(start: today);
      expect(summary(r), 'Une seule fois');
    });
  });

  group('nextDatesLine', () {
    test('lists the remaining occurrences of a short recurrence', () {
      final r = every(10, IntervalUnit.day, const RecurrenceEnd.count(3));
      expect(next(r), 'Prochaines : 27 nov. · 7 déc. · 17 déc.');
    });

    test('lists 4 dates of an endless monthly, with French months', () {
      final r = every(1, IntervalUnit.month, const RecurrenceEnd.never());
      expect(next(r), 'Prochaines : 27 nov. · 27 déc. · 27 janv. · 27 févr.');
    });
  });
}
