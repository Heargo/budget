import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Home total of the month: U+202F groups thousands, U+00A0 before the euro sign.
const spentAll = '2 042,57 €';
const spentAllPlus10 = '2 052,57 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _openAdd(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

final _pill = find.byKey(const Key('add.date'));

Finder _pillText(String text) =>
    find.descendant(of: _pill, matching: find.text(text));

Future<void> _pickDay(WidgetTester tester, String day) async {
  await tester.tap(_pill);
  await tester.pumpAndSettle();
  await tester.tap(find.text(day));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('add.amount')), amount);
  await tester.pump();
}

Future<List<TransactionRow>> _rows(
  WidgetTester tester,
  AppDatabase db,
  String label,
) async => (await tester.runAsync(
  () => (db.select(db.transactions)..where((t) => t.label.equals(label))).get(),
))!;

void main() {
  testWidgets('the date pill says Aujourd\'hui by default', (tester) async {
    await pumpApp(tester);
    await _openAdd(tester);

    expect(_pill, findsOneWidget);
    expect(_pillText("Aujourd'hui"), findsOneWidget);
  });

  testWidgets('the date pill is in English with the English locale', (
    tester,
  ) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Add a transaction'));
    await tester.pumpAndSettle();

    expect(_pillText('Today'), findsOneWidget);
  });

  testWidgets('tapping the pill opens the date picker', (tester) async {
    await pumpApp(tester);
    await _openAdd(tester);

    await tester.tap(_pill);
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsOneWidget);
  });

  testWidgets('choosing yesterday shows Hier, dates the expense yesterday and '
      'counts it in the month total', (tester) async {
    final db = await pumpApp(tester);
    await _openAdd(tester);

    await _pickDay(tester, '26');
    expect(_pillText('Hier'), findsOneWidget);
    await _enterAmount(tester, '10');
    await _tapText(tester, 'Restaurants');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final added = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.amount == -1000).toList();
    expect(added, hasLength(1));
    expect(added.single.date, DateTime(2026, 11, 26));
    expect(find.text(spentAllPlus10), findsOneWidget);
  });

  testWidgets('the last day of the previous month is not in the month '
      'total', (tester) async {
    final db = await pumpApp(tester);
    await _openAdd(tester);

    await tester.tap(_pill);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mois précédent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('31'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(_pillText("Aujourd'hui"), findsNothing);
    expect(_pillText('Hier'), findsNothing);
    await _enterAmount(tester, '10');
    await _tapText(tester, 'Restaurants');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final added = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.amount == -1000).toList();
    expect(added.single.date, DateTime(2026, 10, 31));
    expect(find.text(spentAll), findsOneWidget);
  });

  testWidgets('a future day is not selectable', (tester) async {
    await pumpApp(tester);
    await _openAdd(tester);

    await tester.tap(_pill);
    await tester.pumpAndSettle();
    await tester.tap(find.text('28'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(_pillText("Aujourd'hui"), findsOneWidget);
  });

  testWidgets('a transfer is dated with the chosen day on both movements', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await _openAdd(tester);

    await _tapText(tester, 'Virement');
    await _pickDay(tester, '26');
    await _enterAmount(tester, '300');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final added = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.amount.abs() == 30000).toList();
    expect(added, hasLength(2));
    expect(added.map((t) => t.date), [
      DateTime(2026, 11, 26),
      DateTime(2026, 11, 26),
    ]);
  });

  testWidgets('a monthly repetition from the 10th starts on the 10th', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = (await tester.runAsync(
      () => db.select(db.scheduledPayments).get(),
    ))!.map((p) => p.id).toSet();
    await _openAdd(tester);

    await _pickDay(tester, '10');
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
    await _enterAmount(tester, '9,99');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    final payments = (await tester.runAsync(
      () => db.select(db.scheduledPayments).get(),
    ))!.where((p) => !before.contains(p.id)).toList();
    expect(payments, hasLength(1));
    final payment = (await tester.runAsync(
      () =>
          container(tester)
              .read(scheduledPaymentRepositoryProvider)
              .watchAll()
              .first,
    ))!.singleWhere((p) => p.id == payments.single.id);
    expect(payment.recurrence.start, DateTime(2026, 11, 10));
    expect(payment.recurrence.occurrence(0), DateTime(2026, 11, 10));
    expect(payment.nextDue, DateTime(2026, 12, 10));
    // No category tapped: the entry takes DemoData's default, Courses.
    final entry = (await _rows(
      tester,
      db,
      'Courses',
    )).where((t) => t.amount == -999);
    expect(entry.single.date, DateTime(2026, 11, 10));
  });

  testWidgets('editing a manual entry: the date changes in the base', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await pumpApp(tester);
    await _settle(tester);

    await tester.tap(find.text('Boulangerie').first);
    await tester.pumpAndSettle();
    await _pickDay(tester, '20');
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);

    expect(
      (await _rows(tester, db, 'Boulangerie')).single.date,
      DateTime(2026, 11, 20),
    );
  });

  testWidgets('editing a matched entry: the pill is inert and the date '
      'stays', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await pumpApp(tester);
    await _settle(tester);

    await tester.tap(find.text('Carrefour City').first);
    await tester.pumpAndSettle();
    expect(find.text('Montant et date fixés par la banque'), findsOneWidget);
    await tester.tap(_pill);
    await tester.pumpAndSettle();

    expect(find.byType(DatePickerDialog), findsNothing);
    await _tapText(tester, 'Enregistrer');
    await _settle(tester);
    expect(
      (await _rows(tester, db, 'Carrefour City')).single.date,
      DateTime(2026, 11, 26),
    );
  });
}

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BudgetApp)));
