import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
const _spentNovember = '2 042,57 €';
const _spentOctober = '960,00 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

/// Home on 2026-11-27 over the demo data plus two years of history, so that
/// October 2026 has four operations of 240,00 € (960,00 € in all).
Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase(NativeDatabase.memory());
  await tester.runAsync(() => seedDemoWithHistory(db));
  await pumpApp(tester, database: db);
  await _settle(tester);
}

Future<void> _pickMonth(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(const Key('home.month')));
  await _settle(tester);
  await tester.tap(find.byKey(Key('period.item.$key-01')));
  await _settle(tester);
}

void main() {
  testWidgets('the month button is a semantic button of at least 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpHome(tester);

    final button = find.byKey(const Key('home.month'));
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(button),
      matchesSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('tapping the month opens the picker, newest month first', (
    tester,
  ) async {
    await _pumpHome(tester);
    expect(find.byKey(const Key('period.item.2026-10-01')), findsNothing);

    await tester.tap(find.byKey(const Key('home.month')));
    await _settle(tester);

    final november = find.byKey(const Key('period.item.2026-11-01'));
    final october = find.byKey(const Key('period.item.2026-10-01'));
    expect(november, findsOneWidget);
    expect(october, findsOneWidget);
    expect(
      tester.getTopLeft(november).dy,
      lessThan(tester.getTopLeft(october).dy),
    );
    // No future month.
    expect(find.byKey(const Key('period.item.2026-12-01')), findsNothing);
  });

  testWidgets('October: its total and operations, no forecast', (tester) async {
    await _pumpHome(tester);
    await _pickMonth(tester, '2026-10');

    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('Dépensé en octobre'), findsOneWidget);
    expect(find.text(_spentOctober), findsWidgets);
    expect(find.text(_spentNovember), findsNothing);
    expect(find.text('Dépenses 2026-10 #3'), findsOneWidget);
    expect(find.text('Dépenses 2026-10 #0'), findsOneWidget);
    expect(find.text('Boulangerie'), findsNothing);
    expect(find.text('Prévision fin de mois'), findsNothing);
    expect(find.text('Reste à dépenser'), findsNothing);
    expect(find.text('Soit par jour'), findsNothing);
    expect(find.byKey(const Key('home.balance')), findsOneWidget);
  });

  testWidgets('choosing the current month again brings the forecast back', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _pickMonth(tester, '2026-10');
    expect(find.text('Prévision fin de mois'), findsNothing);

    await _pickMonth(tester, '2026-11');

    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('Dépensé en novembre'), findsOneWidget);
    expect(find.text(_spentNovember), findsOneWidget);
    expect(find.text('Prévision fin de mois'), findsOneWidget);
    expect(find.byKey(const Key('home.balance')), findsOneWidget);
    expect(find.text('Dépenses 2026-10 #3'), findsNothing);
  });

  testWidgets('the account filter applies to the chosen month', (tester) async {
    await _pumpHome(tester);
    await _pickMonth(tester, '2026-10');
    expect(find.text('Dépenses 2026-10 #3'), findsOneWidget);

    // All October operations belong to the current account.
    await tester.tap(find.text('Joint'));
    await _settle(tester);
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('Dépenses 2026-10 #3'), findsNothing);
    expect(find.text(_spentOctober), findsNothing);

    await tester.tap(find.text('Courant'));
    await _settle(tester);
    expect(find.text('Dépenses 2026-10 #3'), findsOneWidget);
    expect(find.text(_spentOctober), findsWidgets);
  });
}
