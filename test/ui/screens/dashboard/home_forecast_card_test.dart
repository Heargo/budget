import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+202F groups thousands, U+00A0 precedes the euro sign.
// Demo data on 2026-11-27, Compte courant: low 2 093,43 € on 30 Nov, 3 013,05 €
// in 30 days (same figures as the Comptes screen).
const _in30Current = 'Dans 30 jours|3 013,05 €';
const _lowCurrent = 'Point bas · 30 nov.|2 093,43 €';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpHome(WidgetTester tester, {AppDatabase? database}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester, database: database);
  await _settle(tester);
}

Future<AppDatabase> _historyDatabase(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

Future<void> _showForecast(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home.carousel.dot.2')));
  await _settle(tester);
}

String _joined(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
  );
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|');
}

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await _settle(tester);
}

Future<void> _openHome(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Accueil'));
  await _settle(tester);
}

void main() {
  testWidgets('the third dot shows the Solde prévu card with its two tiles '
      'and the detail link', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.text('Courant'));
    await _settle(tester);

    await _showForecast(tester);

    expect(find.text('30 jours · détail'), findsOneWidget);
    expect(_joined(tester, 'home.forecast.in30'), _in30Current);
    expect(_joined(tester, 'home.forecast.low'), _lowCurrent);
    // Compact: no legend, no switch.
    expect(find.byKey(const Key('balance.includeVariable')), findsNothing);
  });

  testWidgets('swiping twice reaches the same card', (tester) async {
    await _pumpHome(tester);

    for (var i = 0; i < 2; i++) {
      await tester.drag(
        find.byKey(const Key('home.carousel')),
        const Offset(-600, 0),
      );
      await _settle(tester);
    }

    expect(find.text('30 jours · détail'), findsOneWidget);
  });

  testWidgets('Compte courant: same figures as the Comptes screen', (
    tester,
  ) async {
    await _pumpHome(tester);
    await tester.tap(find.text('Courant'));
    await _settle(tester);
    await _showForecast(tester);
    final in30 = _joined(tester, 'home.forecast.in30');
    final low = _joined(tester, 'home.forecast.low');

    await _openAccounts(tester);

    expect(_joined(tester, 'balance.in30'), in30);
    expect(_joined(tester, 'balance.low'), low);
  });

  testWidgets('Tous: Dans 30 jours is the sum of the three accounts', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _showForecast(tester);
    final home = _joined(tester, 'home.forecast.in30');

    var sum = 0;
    for (final name in ['Compte courant', 'Compte joint', 'Livret A']) {
      await _openAccounts(tester);
      await tester.tap(find.text(name));
      await _settle(tester);
      final value = _joined(tester, 'balance.in30').split('|').last;
      sum += _cents(value);
    }

    expect(home, 'Dans 30 jours|${_format(sum)}');
    expect(sum, isNot(_cents('3 013,05 €')));
  });

  testWidgets('touching the curve on 30 Nov shows the balance and "Assurance '
      'auto −54,20 €"', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.text('Courant'));
    await _settle(tester);
    await _showForecast(tester);

    final rect = tester.getRect(find.byType(LineChart));
    final gesture = await tester.startGesture(
      Offset(rect.left + 2, rect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 600));
    final insurance = find.text('Assurance auto −54,20 €');
    for (var x = 2.0; x < rect.width && insurance.evaluate().isEmpty; x += 2) {
      await gesture.moveTo(Offset(rect.left + x, rect.center.dy));
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(insurance, findsOneWidget);
    expect(find.text('30 nov.'), findsOneWidget);
    expect(find.text('2 093,43 €'), findsWidgets);
    await gesture.up();
  });

  testWidgets('"30 jours · détail" opens Comptes', (tester) async {
    await _pumpHome(tester);
    await _showForecast(tester);

    await tester.tap(find.text('30 jours · détail'));
    await _settle(tester);

    expect(find.text('Solde prévu · Compte courant'), findsOneWidget);
  });

  testWidgets('the variable spending switch of Comptes changes the home card, '
      'the Comptes card keeps following it', (tester) async {
    await _pumpHome(tester, database: await _historyDatabase(tester));
    await _showForecast(tester);
    final before = _joined(tester, 'home.forecast.in30');
    expect(before, startsWith('Dans 30 jours'));

    await _openAccounts(tester);
    final toggle = find.byKey(const Key('balance.includeVariable'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    final comptesBefore = _joined(tester, 'balance.in30');
    await tester.tap(toggle);
    await _settle(tester);
    expect(_joined(tester, 'balance.in30'), isNot(comptesBefore));
    await _openHome(tester);
    await _showForecast(tester);

    final after = _joined(tester, 'home.forecast.in30');
    expect(after, isNot(before));
    expect(after, contains('€'));
  });
}

int _cents(String formatted) {
  final negative = formatted.contains('−');
  final digits = formatted.replaceAll(RegExp(r'[^0-9]'), '');
  return (negative ? -1 : 1) * int.parse(digits);
}

String _format(int cents) {
  final abs = cents.abs();
  final euros = (abs ~/ 100).toString();
  final grouped = euros.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ' ',
  );
  final c = (abs % 100).toString().padLeft(2, '0');
  return '${cents < 0 ? '−' : ''}$grouped,$c €';
}
