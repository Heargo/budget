import 'dart:ui' show Tristate;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Documented test contract for the Season tab:
//  - bar of month m (1-12): Key('stats.season.bar.<m>'), wrapped in a
//    Semantics node that is `selected` when the bar is black (current and
//    next month).
//  - habit row: Key('stats.season.habit.<habit.key>'), containing its texts;
//    its switch: Key('stats.season.habit.<habit.key>.switch') (a Switch).
const _blackFriday = 'cat:cat-misc@11';

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    return db;
  }))!;
  await pumpApp(tester, database: db);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSeason(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Saison'));
  await _settle(tester);
}

String _text(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
  );
  // Plain spaces: the grouping and non-breaking spaces of intl are ignored.
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|')
      .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
}

void main() {
  testWidgets('12 bars; November and December are black', (tester) async {
    await _pump(tester);
    await _openSeason(tester);

    for (var m = 1; m <= 12; m++) {
      final bar = find.byKey(Key('stats.season.bar.$m'));
      expect(bar, findsOneWidget, reason: 'bar $m');
      final selected =
          tester
              .getSemantics(bar)
              .getSemanticsData()
              .flagsCollection
              .isSelected ==
          Tristate.isTrue;
      expect(selected, m == 11 || m == 12, reason: 'bar $m');
    }
  });

  testWidgets('the 5 habits are listed with estimate and history by year', (
    tester,
  ) async {
    await _pump(tester);
    await _openSeason(tester);

    for (final label in [
      'Black Friday',
      'Anniversaire',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Vacances d\'hiver',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    final bf = _text(tester, 'stats.season.habit.$_blackFriday');
    expect(bf, contains('~120 €'));
    expect(bf, contains('2024 : 115 € · 2025 : 125 €'));
    expect(bf, contains('Courant'));
    expect(
      _text(tester, 'stats.season.habit.cat:cat-leisure@2'),
      allOf(contains('~650 €'), contains('Joint')),
    );
    expect(
      _text(tester, 'stats.season.habit.cat:cat-leisure@12'),
      contains('2024 : 400 € · 2025 : 440 €'),
    );
  });

  testWidgets('disabling Black Friday lowers the home forecast in the same '
      'session', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    expect(find.text('2\u202f321,41\u00a0€'), findsOneWidget);

    await _openSeason(tester);
    final sw = find.byKey(const Key('stats.season.habit.$_blackFriday.switch'));
    expect(tester.widget<Switch>(sw).value, isTrue);
    await tester.tap(sw);
    await _settle(tester);
    expect(tester.widget<Switch>(sw).value, isFalse);

    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    expect(find.text('2\u202f201,41\u00a0€'), findsOneWidget);
    expect(find.text('2\u202f321,41\u00a0€'), findsNothing);
  });
}
