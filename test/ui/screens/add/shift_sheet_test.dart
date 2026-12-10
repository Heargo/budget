import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(Key('scheduledList.row.$id'));

final _sheet = find.byKey(const Key('shiftSheet'));
final _effect = find.byKey(const Key('shiftSheet.effect'));
final _pill = find.byKey(const Key('add.date'));

/// A text of the date pill starting with [prefix] (`2 déc.` of `2 déc. 2026`).
Finder _pillStarting(String prefix) => find.descendant(
  of: _pill,
  matching: find.byWidgetPredicate(
    (w) => w is Text && (w.data ?? '').startsWith(prefix),
  ),
);

Finder _inSheet(String text) =>
    find.descendant(of: _sheet, matching: find.text(text));

Finder _inEffect(String text) =>
    find.descendant(of: _effect, matching: find.textContaining(text));

Future<AppDatabase> _openEdit(
  WidgetTester tester,
  String id, {
  Future<void> Function(DriftScheduledPaymentRepository repo)? prepare,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  if (prepare != null) {
    await tester.runAsync(() => prepare(DriftScheduledPaymentRepository(db)));
  }
  await pumpApp(tester, database: db);
  await _settle(tester);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
  final all = find.byKey(const Key('scheduled.all'));
  await tester.ensureVisible(all);
  await tester.pumpAndSettle();
  await tester.tap(all);
  await tester.pumpAndSettle();
  await tester.ensureVisible(_row(id));
  await tester.tap(_row(id));
  await tester.pumpAndSettle();
  return db;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(_pill);
  await tester.pumpAndSettle();
}

Future<void> _pickDay(WidgetTester tester, String day) async {
  await tester.tap(_inSheet(day));
  await tester.pumpAndSettle();
}

Future<void> _validate(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('shiftSheet.ok')));
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('add.save')));
  await _settle(tester);
}

Future<ScheduledPayment> _stored(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async =>
    (await tester.runAsync(() => DriftScheduledPaymentRepository(db).getAll()))!
        .firstWhere((p) => p.id == id);

/// Whether [day] can be chosen in the sheet's calendar, whichever way the
/// bounds are expressed (first/last date or a predicate).
bool _selectable(WidgetTester tester, DateTime day) {
  final picker = tester.widget<CalendarDatePicker>(
    find.descendant(of: _sheet, matching: find.byType(CalendarDatePicker)),
  );
  final inRange =
      !day.isBefore(picker.firstDate) && !day.isAfter(picker.lastDate);
  final predicate = picker.selectableDayPredicate;
  return inRange && (predicate == null || predicate(day));
}

/// Loyer as an old payment: started in September, materialized until the
/// eve, next due 2 Dec.
Future<void> _oldRent(DriftScheduledPaymentRepository repo) async {
  final p = (await repo.getAll()).firstWhere((p) => p.id == 'sp-04');
  await repo.upsert(
    ScheduledPayment(
      id: p.id,
      accountId: p.accountId,
      amount: p.amount,
      categoryId: p.categoryId,
      label: p.label,
      kind: p.kind,
      recurrence: RecurrencePreset.monthly.toRecurrence(
        start: DateTime(2026, 9, 2),
      ),
      materializedThrough: DateTime(2026, 11, 26),
    ),
  );
}

Future<void> _shiftedRent(DriftScheduledPaymentRepository repo) async {
  final p = (await repo.getAll()).firstWhere((p) => p.id == 'sp-04');
  await repo.upsert(
    p.copyWith(shift: (from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 9))),
  );
}

void main() {
  testWidgets('editing Loyer, the date pill says the next due date (2 déc.), '
      'not the first occurrence of the recurrence', (tester) async {
    await _openEdit(tester, 'sp-04', prepare: _oldRent);

    expect(_pillStarting('2 déc.'), findsOneWidget);
    expect(_pillStarting('2 sept.'), findsNothing);
  });

  testWidgets('the pill opens the "Prochaine échéance" sheet, not the date '
      'picker of the entry', (tester) async {
    await _openEdit(tester, 'sp-04');

    await _openSheet(tester);

    expect(_sheet, findsOneWidget);
    expect(find.byType(DatePickerDialog), findsNothing);
    expect(_inSheet('Prochaine échéance'), findsOneWidget);
    expect(
      find.descendant(
        of: _sheet,
        matching: find.textContaining('Loyer · prévue le'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('shiftSheet.scope.one')), findsOneWidget);
    expect(find.byKey(const Key('shiftSheet.scope.series')), findsOneWidget);
    expect(
      find.descendant(of: _sheet, matching: find.byType(CalendarDatePicker)),
      findsOneWidget,
    );
    expect(_inSheet('Cette échéance'), findsOneWidget);
    expect(_inSheet('Toute la série'), findsOneWidget);
    expect(_inEffect('Date inchangée'), findsOneWidget);
  });

  testWidgets('a one-off payment has no scope segments', (tester) async {
    await _openEdit(
      tester,
      'sp-once',
      prepare: (repo) => repo.upsert(
        ScheduledPayment(
          id: 'sp-once',
          accountId: 'acc-current',
          amount: const Money(-1000),
          label: 'Cadeau',
          kind: ScheduledPaymentKind.bill,
          recurrence: RecurrencePreset.once.toRecurrence(
            start: DateTime(2026, 12, 5),
          ),
        ),
      ),
    );

    await _openSheet(tester);

    expect(_sheet, findsOneWidget);
    expect(find.byKey(const Key('shiftSheet.scope.one')), findsNothing);
    expect(find.byKey(const Key('shiftSheet.scope.series')), findsNothing);
  });

  testWidgets('one-off payment: choosing 20 déc. makes it the due date', (
    tester,
  ) async {
    final db = await _openEdit(
      tester,
      'sp-once',
      prepare: (repo) => repo.upsert(
        ScheduledPayment(
          id: 'sp-once',
          accountId: 'acc-current',
          amount: const Money(-1000),
          label: 'Cadeau',
          kind: ScheduledPaymentKind.bill,
          recurrence: RecurrencePreset.once.toRecurrence(
            start: DateTime(2026, 12, 5),
          ),
        ),
      ),
    );
    await _openSheet(tester);

    await _pickDay(tester, '20');
    await _validate(tester);
    await _save(tester);

    final p = await _stored(tester, db, 'sp-once');
    expect(p.nextDue, DateTime(2026, 12, 20));
    expect(p.recurrence.start, DateTime(2026, 12, 20));
    expect(p.shift, isNull);
  });

  testWidgets('"Cette échéance": 9 déc. shows the effect, Valider closes the '
      'sheet and the pill follows', (tester) async {
    await _openEdit(tester, 'sp-04');
    await _openSheet(tester);

    await _pickDay(tester, '9');

    expect(_inEffect('Seulement le'), findsOneWidget);
    expect(
      _inEffect('Les échéances suivantes restent le 2 de chaque mois.'),
      findsOneWidget,
    );
    await _validate(tester);
    expect(_sheet, findsNothing);
    expect(_pillStarting('9 déc.'), findsOneWidget);
    expect(find.textContaining('décalée du'), findsOneWidget);
    expect(find.textContaining('les suivantes ne bougent pas'), findsOneWidget);
  });

  testWidgets('"Cette échéance" 9 déc. then Enregistrer: stored as a shift, '
      'toast, and the list shows 9 déc. with "Décalée"', (tester) async {
    final db = await _openEdit(tester, 'sp-04');
    await _openSheet(tester);
    await _pickDay(tester, '9');
    await _validate(tester);

    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final toast = find.byKey(const Key('toast'));
    expect(toast, findsOneWidget);
    expect(
      find.descendant(of: toast, matching: find.textContaining('décalée au')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: toast,
        matching: find.textContaining('les suivantes ne bougent pas'),
      ),
      findsOneWidget,
    );
    await _settle(tester);
    final p = await _stored(tester, db, 'sp-04');
    expect(p.shift, (from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 9)));
    expect(p.recurrence.start, DateTime(2026, 12, 2));
    expect(
      find.descendant(of: _row('sp-04'), matching: find.text('9')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('sp-04'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Text &&
              RegExp(r'^Décalée · prévue le 2 déc\.?.* · Compte courant$')
                  .hasMatch(w.data ?? ''),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('"Cette échéance" bounds: from tomorrow to the eve of the next '
      'original due date', (tester) async {
    await _openEdit(tester, 'sp-04');
    await _openSheet(tester);

    expect(_selectable(tester, DateTime(2026, 11, 27)), isFalse);
    expect(_selectable(tester, DateTime(2026, 11, 28)), isTrue);
    expect(_selectable(tester, DateTime(2027, 1, 1)), isTrue);
    expect(_selectable(tester, DateTime(2027, 1, 2)), isFalse);
    expect(_selectable(tester, DateTime(2027, 1, 3)), isFalse);
  });

  testWidgets('"Cette échéance": touching 2 Jan in January changes nothing', (
    tester,
  ) async {
    await _openEdit(tester, 'sp-04');
    await _openSheet(tester);
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();

    await _pickDay(tester, '2');

    expect(_inEffect('Date inchangée'), findsOneWidget);
  });

  testWidgets('"Toute la série" bounds: up to 31 Dec of next year', (
    tester,
  ) async {
    await _openEdit(tester, 'sp-04');
    await _openSheet(tester);

    await tester.tap(find.byKey(const Key('shiftSheet.scope.series')));
    await tester.pumpAndSettle();

    expect(_selectable(tester, DateTime(2026, 11, 27)), isFalse);
    expect(_selectable(tester, DateTime(2027, 1, 2)), isTrue);
    expect(_selectable(tester, DateTime(2027, 12, 31)), isTrue);
    expect(_selectable(tester, DateTime(2028, 1, 1)), isFalse);
  });

  testWidgets('"Toute la série" 9 déc.: effect text, then Enregistrer stores '
      'a new start and no shift', (tester) async {
    final db = await _openEdit(tester, 'sp-04');
    await _openSheet(tester);
    await tester.tap(find.byKey(const Key('shiftSheet.scope.series')));
    await tester.pumpAndSettle();

    await _pickDay(tester, '9');

    expect(_inEffect('À partir du'), findsOneWidget);
    expect(_inEffect('le 9 de chaque mois'), findsOneWidget);
    expect(
      _inEffect(
        'Toutes les échéances à venir suivent la nouvelle date. '
        'Les opérations déjà créées ne bougent pas.',
      ),
      findsOneWidget,
    );
    await _validate(tester);
    expect(find.textContaining('série décalée à partir du'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add.save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byKey(const Key('toast')),
        matching: find.textContaining('Échéances décalées à partir du'),
      ),
      findsOneWidget,
    );
    await _settle(tester);

    final p = await _stored(tester, db, 'sp-04');
    expect(p.shift, isNull);
    expect(p.recurrence.start, DateTime(2026, 12, 9));
    expect(p.nextDue, DateTime(2026, 12, 9));
    expect(p.recurrence.occurrence(1), DateTime(2027, 1, 9));
    expect(p.recurrence.occurrence(2), DateTime(2027, 2, 9));
  });

  testWidgets('shifting an already shifted due date 9 -> 12 déc. keeps '
      '"prévue le 2 déc."', (tester) async {
    final db = await _openEdit(tester, 'sp-04', prepare: _shiftedRent);
    expect(_pillStarting('9 déc.'), findsOneWidget);
    await _openSheet(tester);

    await _pickDay(tester, '12');
    await _validate(tester);
    await _save(tester);

    final p = await _stored(tester, db, 'sp-04');
    expect(p.shift, (from: DateTime(2026, 12, 2), to: DateTime(2026, 12, 12)));
  });

  testWidgets('going back to 2 déc. clears the shift', (tester) async {
    final db = await _openEdit(tester, 'sp-04', prepare: _shiftedRent);
    await _openSheet(tester);

    await _pickDay(tester, '2');
    await _validate(tester);
    await _save(tester);

    final p = await _stored(tester, db, 'sp-04');
    expect(p.shift, isNull);
    expect(p.nextDue, DateTime(2026, 12, 2));
  });

  testWidgets('a new entry keeps the usual date picker', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();

    await tester.tap(_pill);
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(_sheet, findsNothing);
  });
}
