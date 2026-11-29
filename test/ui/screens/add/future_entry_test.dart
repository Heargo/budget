import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../helpers/pump_app.dart';

final _pill = find.byKey(const Key('add.date'));

Finder _pillText(String text) =>
    find.descendant(of: _pill, matching: find.text(text));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openAdd(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

/// Opens the picker, goes [months] months forward, taps [day] and confirms.
Future<void> _pickDay(WidgetTester tester, String day, {int months = 0}) async {
  await tester.tap(_pill);
  await tester.pumpAndSettle();
  for (var i = 0; i < months; i++) {
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(day));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('add.amount')), amount);
  await tester.pump();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<List<ScheduledPayment>> _payments(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(
  () => DriftScheduledPaymentRepository(db).getAll(),
))!;

Future<int> _transactionCount(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.select(db.transactions).get()))!.length;

Finder _save() => find.byKey(const Key('add.save'));

void main() {
  testWidgets('a new entry can be dated up to 31 Dec of next year', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAdd(tester);
    await tester.tap(_pill);
    await tester.pumpAndSettle();

    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.lastDate, DateTime(2027, 12, 31));
  });

  testWidgets('editing an operation keeps the upper bound at today', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _settle(tester);
    await tester.tap(find.text('Boulangerie').first);
    await tester.pumpAndSettle();
    await tester.tap(_pill);
    await tester.pumpAndSettle();

    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.lastDate, DateTime(2026, 11, 27));
  });

  testWidgets('tomorrow reads Demain and the button says Programmer', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAdd(tester);
    expect(
      find.descendant(of: _save(), matching: find.text('Enregistrer')),
      findsOneWidget,
    );

    await _pickDay(tester, '28');

    expect(_pillText('Demain'), findsOneWidget);
    expect(
      find.descendant(of: _save(), matching: find.text('Programmer')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _save(), matching: find.text('Enregistrer')),
      findsNothing,
    );
  });

  testWidgets('going back to today brings Enregistrer back', (tester) async {
    await pumpApp(tester);
    await _openAdd(tester);
    await _pickDay(tester, '28');
    expect(_pillText('Demain'), findsOneWidget);
    await _pickDay(tester, '27');

    expect(_pillText("Aujourd'hui"), findsOneWidget);
    expect(
      find.descendant(of: _save(), matching: find.text('Enregistrer')),
      findsOneWidget,
    );
  });

  testWidgets('a 120 € expense dated 15 Dec is saved as a one-off bill, not '
      'as an operation, with the confirmation message', (tester) async {
    final db = await pumpApp(tester);
    final before = await _payments(tester, db);
    final transactions = await _transactionCount(tester, db);
    await _openAdd(tester);

    await _pickDay(tester, '15', months: 1);
    await _enterAmount(tester, '120');
    await _tapText(tester, 'Restaurants');
    await _tapText(tester, 'Programmer');
    await _settle(tester);

    expect(find.text('Programmé pour le 15 déc.'), findsOneWidget);
    expect(await _transactionCount(tester, db), transactions);
    final added = (await _payments(
      tester,
      db,
    )).where((p) => !before.any((b) => b.id == p.id));
    expect(added, hasLength(1));
    final p = added.single;
    expect(p.kind, ScheduledPaymentKind.bill);
    expect(p.amount.cents, -12000);
    expect(p.recurrence.start, DateTime(2026, 12, 15));
    expect(p.recurrence.end, isA<CountEnd>().having((e) => e.n, 'n', 1));
    expect(p.nextDue, DateTime(2026, 12, 15));
  });

  testWidgets('a future income is saved as an income payment', (tester) async {
    final db = await pumpApp(tester);
    final before = await _payments(tester, db);
    await _openAdd(tester);

    await _tapText(tester, 'Revenu');
    await _pickDay(tester, '15', months: 1);
    await _enterAmount(tester, '500');
    await _tapText(tester, 'Programmer');
    await _settle(tester);

    final added = (await _payments(
      tester,
      db,
    )).where((p) => !before.any((b) => b.id == p.id));
    expect(added, hasLength(1));
    expect(added.single.kind, ScheduledPaymentKind.income);
    expect(added.single.amount.cents, 50000);
    expect(added.single.nextDue, DateTime(2026, 12, 15));
  });

  testWidgets('a future transfer is saved as a transfer payment', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = await _payments(tester, db);
    final transactions = await _transactionCount(tester, db);
    await _openAdd(tester);

    await _tapText(tester, 'Virement');
    await _pickDay(tester, '15', months: 1);
    await _enterAmount(tester, '300');
    await _tapText(tester, 'Programmer');
    await _settle(tester);

    expect(await _transactionCount(tester, db), transactions);
    final added = (await _payments(
      tester,
      db,
    )).where((p) => !before.any((b) => b.id == p.id));
    expect(added, hasLength(1));
    expect(added.single.kind, ScheduledPaymentKind.transfer);
    expect(added.single.toAccountId, isNotNull);
    expect(added.single.toAccountId, isNot(added.single.accountId));
    expect(added.single.nextDue, DateTime(2026, 12, 15));
  });

  testWidgets('a monthly expense from 5 Jan 2027 starts on 5 Jan, with no '
      'operation today', (tester) async {
    final db = await pumpApp(tester);
    final before = await _payments(tester, db);
    final transactions = await _transactionCount(tester, db);
    await _openAdd(tester);

    await _pickDay(tester, '5', months: 2);
    await _tapText(tester, 'Répétition');
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Chaque mois'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Valider'),
      ),
    );
    await tester.pumpAndSettle();
    await _enterAmount(tester, '45');
    await _tapText(tester, 'Programmer');
    await _settle(tester);

    expect(await _transactionCount(tester, db), transactions);
    final added = (await _payments(
      tester,
      db,
    )).where((p) => !before.any((b) => b.id == p.id));
    expect(added, hasLength(1));
    final p = added.single;
    expect(p.recurrence.start, DateTime(2027, 1, 5));
    expect(p.recurrence.interval, const Interval(1, IntervalUnit.month));
    expect(p.recurrence.end, isA<NeverEnd>());
    expect(p.nextDue, DateTime(2027, 1, 5));
  });
}
