import 'dart:ui' show Tristate;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/habit_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Documented test contract for the Season tab:
//  - bar of month m (1-12): Key('stats.season.bar.<m>'), wrapped in a
//    Semantics node that is `selected` when the bar is black (current and
//    next month).
//  - habit row: Key('stats.season.habit.<habit.key>'), containing its texts;
//    its switch: Key('stats.season.habit.<habit.key>.switch') (a Switch).
//  - habits are sorted by estimated amount, largest first; only those of at
//    least 50 EUR are visible. The others are folded under a row
//    Key('stats.season.moreHabits') reading "N autres habitudes" (fr) or
//    "N other habits" (en); tapping it shows them, each with its switch.
const _blackFriday = 'cat:cat-misc@11';

Future<void> _pump(
  WidgetTester tester, {
  bool smallHabits = false,
  bool november = false,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    if (smallHabits) await addSmallHabits(db, november: november);
    return db;
  }))!;
  await pumpApp(tester, database: db, locale: locale);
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

  testWidgets('the 5 big habits (50 EUR or more) are listed with estimate and '
      'history by year', (tester) async {
    await _pump(tester);
    await _openSeason(tester);

    for (final label in [
      'Black Friday',
      'Anniversaire',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Vacances d\'hiver',
    ]) {
      expect(find.textContaining(label), findsOneWidget, reason: label);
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
    expect(find.text('2\u202f320,88\u00a0€'), findsOneWidget);

    await _openSeason(tester);
    final sw = find.byKey(const Key('stats.season.habit.$_blackFriday.switch'));
    expect(tester.widget<Switch>(sw).value, isTrue);
    await tester.tap(sw);
    await _settle(tester);
    expect(tester.widget<Switch>(sw).value, isFalse);

    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    expect(find.text('2\u202f212,98\u00a0€'), findsOneWidget);
    expect(find.text('2\u202f320,88\u00a0€'), findsNothing);
  });

  testWidgets('the demo habits are sorted by estimated amount, largest first', (
    tester,
  ) async {
    await _pump(tester);
    await _openSeason(tester);

    // 650 (Vacances d'hiver), 420 (Cadeaux), 180 (Soldes), 120 (Black Friday),
    // 60 (Anniversaire).
    const keys = [
      'cat:cat-leisure@2',
      'cat:cat-leisure@12',
      'cat:cat-misc@1',
      'cat:cat-misc@11',
      'cat:cat-restaurants@12',
    ];
    final tops = [
      for (final k in keys)
        tester.getTopLeft(find.byKey(Key('stats.season.habit.$k'))).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
    expect(tops.toSet(), hasLength(5));
  });

  testWidgets('without a small habit there is no folded row', (tester) async {
    await _pump(tester);
    await _openSeason(tester);

    expect(find.byKey(const Key('stats.season.moreHabits')), findsNothing);
  });

  testWidgets('habits under 50 EUR are folded under "2 autres habitudes"; '
      'tapping it shows them with their switches', (tester) async {
    await _pump(tester, smallHabits: true);
    await _openSeason(tester);

    for (final label in [
      'Black Friday',
      'Anniversaire',
      'Cadeaux de Noël',
      'Soldes d\'hiver',
      'Vacances d\'hiver',
    ]) {
      expect(find.textContaining(label), findsOneWidget, reason: label);
    }
    expect(find.textContaining('Fleurs maman'), findsNothing);
    expect(find.textContaining('Timbres fiscaux'), findsNothing);
    final more = find.byKey(const Key('stats.season.moreHabits'));
    expect(more, findsOneWidget);
    expect(
      find.descendant(of: more, matching: find.text('2 autres habitudes')),
      findsOneWidget,
    );

    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();

    const flowers = 'stats.season.habit.label:fleurs maman@5';
    const stamps = 'stats.season.habit.label:timbres fiscaux@9';
    expect(find.textContaining('Fleurs maman'), findsOneWidget);
    expect(find.textContaining('Timbres fiscaux'), findsOneWidget);
    expect(_text(tester, flowers), contains('~40 €'));
    expect(_text(tester, flowers), contains('2024 : 38 € · 2025 : 42 €'));
    expect(_text(tester, stamps), contains('~33 €'));
    // Largest first among the folded ones too: 40 EUR above 33 EUR.
    expect(
      tester.getTopLeft(find.byKey(const Key(flowers))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key(stamps))).dy),
    );
    expect(
      tester.widget<Switch>(find.byKey(const Key('$flowers.switch'))).value,
      isTrue,
    );
    expect(
      tester.widget<Switch>(find.byKey(const Key('$stamps.switch'))).value,
      isTrue,
    );
  });

  testWidgets('the folded row is labelled in English too', (tester) async {
    await _pump(tester, smallHabits: true, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Statistics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Season'));
    await _settle(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('stats.season.moreHabits')),
        matching: find.text('2 other habits'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a folded habit that is enabled still counts in the home '
      'forecast, and switching it off removes it', (tester) async {
    await _pump(tester, smallHabits: true, november: true);
    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    // 2 320,88 EUR + 40 EUR for Chocolats (folded in the Season tab).
    expect(find.text('2\u202f360,88\u00a0€'), findsOneWidget);

    await _openSeason(tester);
    expect(find.text('Chocolats'), findsNothing);
    final more = find.byKey(const Key('stats.season.moreHabits'));
    expect(
      find.descendant(of: more, matching: find.text('3 autres habitudes')),
      findsOneWidget,
    );
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();
    final sw = find.byKey(
      const Key('stats.season.habit.label:chocolats@11.switch'),
    );
    await tester.ensureVisible(sw);
    await tester.tap(sw);
    await _settle(tester);

    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    // Habits part back to 120 EUR, and the Chocolats operations of 2024 and
    // 2025 (35 and 45 EUR) are variable again: the November coefficient goes
    // from 0,9616 to 0,9992 and the variable part from 10 411 to 10 817:
    // 204 257 + 10 817 + 5 420 + 12 000 = 232 494.
    expect(find.text('2\u202f324,94\u00a0€'), findsOneWidget);
    expect(find.text('2\u202f360,88\u00a0€'), findsNothing);
  });
}
