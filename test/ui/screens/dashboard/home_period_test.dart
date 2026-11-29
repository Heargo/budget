import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/budget_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _spentWeek = '27,60 €';
const _remainingWeek = '2 142,40 €';
const _spentDay = '4,20 €';
const _spentYear = '12 802,57 €';
const _averageYear = '1 163,87 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

/// Home on 2026-11-27 (a Friday) over the demo data plus two years of
/// history; the current account has a budget of 9 300,00 EUR a month.
Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase(NativeDatabase.memory());
  await tester.runAsync(() async {
    await seedDemoWithHistory(db);
    await setAccountBudget(db, DemoData.currentAccountId, 930000);
  });
  await pumpApp(tester, database: db);
  await _settle(tester);
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home.month')));
  await _settle(tester);
}

Future<void> _pick(WidgetTester tester, String unit, String start) async {
  await _openSheet(tester);
  await tester.tap(find.byKey(Key('period.unit.$unit')));
  await _settle(tester);
  await tester.tap(find.byKey(Key('period.item.$start')));
  await _settle(tester);
}

Finder _item(String start) => find.byKey(Key('period.item.$start'));

void main() {
  testWidgets('the sheet has four segments and the months, newest first', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    for (final unit in ['day', 'week', 'month', 'year']) {
      expect(
        find.byKey(Key('period.unit.$unit')),
        findsOneWidget,
        reason: unit,
      );
    }
    expect(find.byKey(const Key('period.today')), findsOneWidget);
    expect(_item('2026-11-01'), findsOneWidget);
    expect(_item('2026-10-01'), findsOneWidget);
    expect(
      tester.getTopLeft(_item('2026-11-01')).dy,
      lessThan(tester.getTopLeft(_item('2026-10-01')).dy),
    );
    expect(_item('2026-12-01'), findsNothing);
  });

  testWidgets('Week: 23-29 Nov. first, then the week before, none ahead', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);
    await tester.tap(find.byKey(const Key('period.unit.week')));
    await _settle(tester);

    expect(find.text('23–29 nov.'), findsOneWidget);
    expect(_item('2026-11-23'), findsOneWidget);
    expect(_item('2026-11-16'), findsOneWidget);
    expect(
      tester.getTopLeft(_item('2026-11-23')).dy,
      lessThan(tester.getTopLeft(_item('2026-11-16')).dy),
    );
    expect(_item('2026-11-30'), findsNothing);
  });

  testWidgets('Day: today first, the 13 days before, none ahead', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);
    await tester.tap(find.byKey(const Key('period.unit.day')));
    await _settle(tester);

    expect(_item('2026-11-27'), findsOneWidget);
    expect(
      tester.getTopLeft(_item('2026-11-27')).dy,
      lessThan(tester.getTopLeft(_item('2026-11-26')).dy),
    );
    expect(_item('2026-11-28'), findsNothing);
  });

  testWidgets('choosing the week: its title, spent, remaining, no forecast', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _pick(tester, 'week', '2026-11-23');

    // The sheet is closed, the button shows the week.
    expect(find.byKey(const Key('period.today')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('home.month')),
        matching: find.text('23–29 nov.'),
      ),
      findsOneWidget,
    );
    expect(find.text('Dépenses de la semaine'), findsOneWidget);
    expect(find.text(_spentWeek), findsWidgets);
    expect(find.text('Reste à dépenser'), findsOneWidget);
    expect(find.text(_remainingWeek), findsWidgets);
    expect(find.text('Prévision fin de mois'), findsNothing);
    expect(find.text('Moyenne par mois'), findsNothing);
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.text('Carrefour City'), findsOneWidget);
    expect(find.text('Pharmacie'), findsNothing);
  });

  testWidgets('choosing today: the day title and the operations of the day', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _pick(tester, 'day', '2026-11-27');

    expect(find.text('Dépenses du jour'), findsOneWidget);
    expect(find.text(_spentDay), findsWidgets);
    expect(find.text('Boulangerie'), findsOneWidget);
    expect(find.text('Carrefour City'), findsNothing);
    expect(find.text('Prévision fin de mois'), findsNothing);
  });

  testWidgets('choosing 2026: spent, budget tiles and the monthly average', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _pick(tester, 'year', '2026-01-01');

    expect(find.text("Dépenses de l'année"), findsOneWidget);
    expect(find.text(_spentYear), findsWidgets);
    expect(find.text('Moyenne par mois'), findsOneWidget);
    expect(find.text(_averageYear), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsNothing);
  });

  testWidgets('the month keeps its title, forecast and no average', (
    tester,
  ) async {
    await _pumpHome(tester);

    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsOneWidget);
    expect(find.text('Moyenne par mois'), findsNothing);
  });

  testWidgets('"Revenir à aujourd\'hui" goes back to the current month', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _pick(tester, 'week', '2026-11-23');
    expect(find.text('Prévision fin de mois'), findsNothing);

    await _openSheet(tester);
    await tester.tap(find.byKey(const Key('period.today')));
    await _settle(tester);

    expect(find.byKey(const Key('period.today')), findsNothing);
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsOneWidget);
  });
}
