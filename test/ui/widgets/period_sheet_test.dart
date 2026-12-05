import 'dart:ui' show CheckedState;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/ui/widgets/period_sheet.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

// Literal amounts, whole euros as in the mockup (fmt(x, 0)). U+202F groups
// thousands, U+00A0 precedes the euro sign.
const _nov = '2 043 €'; // 2 042,57 EUR spent in November 2026
const _oct = '960 €'; // history: 1.00 x 0.96 x 1000 EUR
const _sep = '1 080 €';
const _aug = '1 280 €';
const _jul = '1 220 €';
const _jun = '1 020 €';
const _year2026 = '12 803 €'; // 12 802,57 EUR
const _year2025 = '13 160 €';
const _week = '117 €'; // 117,39 EUR, 23-29 Nov.
const _day27 = '4 €'; // 4,20 EUR
const _day26 = '68 €'; // 68,40 EUR

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void _bigView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpHome(WidgetTester tester, {bool history = false}) async {
  _bigView(tester);
  if (history) {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.runAsync(() => seedDemoWithHistory(db));
    await pumpApp(tester, database: db);
  } else {
    await pumpApp(tester);
  }
  await _settle(tester);
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home.month')));
  await _settle(tester);
}

Future<void> _unit(WidgetTester tester, String unit) async {
  await tester.tap(find.byKey(Key('period.unit.$unit')));
  await _settle(tester);
}

Finder _item(String start) => find.byKey(Key('period.item.$start'));

Finder _in(String start, Finder matching) =>
    find.descendant(of: _item(start), matching: matching);

/// (has a checked state, is checked, is in an exclusive group) over the row's
/// semantics subtree: the radio button.
({bool radio, bool checked, bool group}) _radio(
  WidgetTester tester,
  String start,
) {
  var radio = false;
  var checked = false;
  var group = false;
  void visit(SemanticsNode node) {
    final flags = node.getSemanticsData().flagsCollection;
    if (flags.isChecked != CheckedState.none) radio = true;
    if (flags.isChecked == CheckedState.isTrue) checked = true;
    if (flags.isInMutuallyExclusiveGroup) group = true;
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(_item(start)));
  return (radio: radio, checked: checked, group: group);
}

void main() {
  testWidgets('the sheet has the title "Période affichée"', (tester) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    expect(find.text('Période affichée'), findsOneWidget);
  });

  testWidgets('the sheet is white, without Material tint, rounded 32 on top', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    final material = tester.widget<Material>(
      find
          .ancestor(
            of: find.byType(PeriodSheet),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, const Color(0xFFFFFFFF));
    expect(
      material.surfaceTintColor == null ||
          material.surfaceTintColor == Colors.transparent,
      isTrue,
      reason: 'no surface tint: ${material.surfaceTintColor}',
    );
    expect(
      material.shape,
      const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    );
  });

  testWidgets('Month: November is current with its spent, selected', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    expect(_in('2026-11-01', find.text('Novembre 2026')), findsOneWidget);
    expect(
      _in('2026-11-01', find.text('Mois en cours · prévision')),
      findsOneWidget,
    );
    expect(_in('2026-11-01', find.text(_nov)), findsOneWidget);
    final r = _radio(tester, '2026-11-01');
    expect(r.radio, isTrue);
    expect(r.checked, isTrue);
    expect(r.group, isTrue);
  });

  testWidgets('Month: the 6 last months, newest first, "Réel", not selected', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    final starts = [
      '2026-11-01',
      '2026-10-01',
      '2026-09-01',
      '2026-08-01',
      '2026-07-01',
      '2026-06-01',
    ];
    for (final s in starts) {
      expect(_item(s), findsOneWidget, reason: s);
    }
    for (var i = 1; i < starts.length; i++) {
      expect(
        tester.getTopLeft(_item(starts[i - 1])).dy,
        lessThan(tester.getTopLeft(_item(starts[i])).dy),
        reason: starts[i],
      );
      expect(_in(starts[i], find.text('Réel')), findsOneWidget);
      final r = _radio(tester, starts[i]);
      expect(r.radio, isTrue, reason: starts[i]);
      expect(r.checked, isFalse, reason: starts[i]);
    }
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('Juin 2026'), findsOneWidget);
  });

  testWidgets('Month with history: the spent of each past month', (
    tester,
  ) async {
    await _pumpHome(tester, history: true);
    await _openSheet(tester);

    expect(_in('2026-11-01', find.text(_nov)), findsOneWidget);
    expect(_in('2026-10-01', find.text(_oct)), findsOneWidget);
    expect(_in('2026-09-01', find.text(_sep)), findsOneWidget);
    expect(_in('2026-08-01', find.text(_aug)), findsOneWidget);
    expect(_in('2026-07-01', find.text(_jul)), findsOneWidget);
    expect(_in('2026-06-01', find.text(_jun)), findsOneWidget);
  });

  testWidgets('Day: label, secondary line, spent and radio on each row', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);
    await _unit(tester, 'day');

    expect(_in('2026-11-27', find.text(_day27)), findsOneWidget);
    expect(_in('2026-11-26', find.text(_day26)), findsOneWidget);
    for (final s in ['2026-11-27', '2026-11-26']) {
      expect(_in(s, find.byType(Text)), findsNWidgets(3), reason: s);
      expect(_radio(tester, s).radio, isTrue, reason: s);
      // The shown period is the month: no day is selected.
      expect(_radio(tester, s).checked, isFalse, reason: s);
    }
  });

  testWidgets('Week: spent and radio; the chosen week is selected on reopen', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);
    await _unit(tester, 'week');

    expect(_in('2026-11-23', find.text(_week)), findsOneWidget);
    expect(_in('2026-11-23', find.byType(Text)), findsNWidgets(3));
    expect(_radio(tester, '2026-11-23').radio, isTrue);
    expect(_radio(tester, '2026-11-23').checked, isFalse);

    await tester.tap(_item('2026-11-23'));
    await _settle(tester);
    await _openSheet(tester);

    expect(_radio(tester, '2026-11-23').checked, isTrue);
    expect(_radio(tester, '2026-11-16').checked, isFalse);
  });

  testWidgets('Year: spent and radio per year', (tester) async {
    await _pumpHome(tester, history: true);
    await _openSheet(tester);
    await _unit(tester, 'year');

    expect(_in('2026-01-01', find.text('2026')), findsOneWidget);
    expect(_in('2026-01-01', find.text(_year2026)), findsOneWidget);
    expect(_in('2025-01-01', find.text(_year2025)), findsOneWidget);
    expect(_in('2026-01-01', find.byType(Text)), findsNWidgets(3));
    expect(_radio(tester, '2026-01-01').radio, isTrue);
    expect(_radio(tester, '2025-01-01').checked, isFalse);
  });

  testWidgets('"Revenir à aujourd\'hui" is a full-width outlined button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _settle(tester);
    await _openSheet(tester);

    final button = find.byType(OutlinedButton);
    expect(button, findsOneWidget);
    expect(
      find.descendant(of: button, matching: find.text("Revenir à aujourd'hui")),
      findsOneWidget,
    );
    expect(tester.getSize(button).height, 48);
    expect(tester.getSize(button).width, 350, reason: '390 minus 2 x 20');
    expect(find.byKey(const Key('period.today')), findsOneWidget);
  });

  testWidgets('the note under the button explains the budget and forecast', (
    tester,
  ) async {
    await _pumpHome(tester);
    await _openSheet(tester);

    expect(
      find.text(
        "Budget de la période au prorata du budget mensuel. La prévision n'existe que pour le mois en cours.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('the home period button shows "Novembre 2026" at 390 dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _settle(tester);

    final label = find.descendant(
      of: find.byKey(const Key('home.month')),
      matching: find.text('Novembre 2026'),
    );
    expect(label, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(label);
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(tester.getSize(label).width, greaterThan(100));
  });
}
