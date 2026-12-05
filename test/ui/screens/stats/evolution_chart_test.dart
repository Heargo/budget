import 'dart:ui' show Tristate;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/ui/screens/stats/evolution_chart.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:budget/ui/widgets/chart_legend.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Contract (C06), public symbols the tests rely on:
// - `EvolutionChart` (lib/ui/screens/stats/evolution_chart.dart), key
//   `stats.evolution.chart`: `lines` (List<EvolutionLine>), `areaColor`,
//   `gridColor`, `tickColor`, `selectedDay` (int?). Plot area = widget rect
//   minus 48 dp on the left; day d of an n-day month sits at
//   left + 48 + (d - 1) / (n - 1) * (width - 48).
// - `EvolutionLine`: `id` (thisMonth, projection, average, lastYear, budget),
//   `color`, `strokeWidth`, `dash` (List<double>?), `opacity` (1 or 0.15).
// - `ChartLegendEntry` (lib/ui/widgets/chart_legend.dart), keys
//   `stats.evolution.legend.<id>`: `color`, `strokeWidth`, `dash`,
//   `selected`, `dimmed`; semantics button + selected.
// - Card: key `stats.evolution.card` (white). Tip: key `stats.evolution.tip`
//   (ink Container, radius 12, live region), `stats.evolution.tip.date`,
//   `stats.evolution.tip.row.<id>` (Texts: name, value) and
//   `stats.evolution.tip.row.<id>.dot` (coloured dot). Help text under legend.
// Clock 2026-11-27. DemoData cumuls, all accounts: 16 Nov 1 735,15 EUR,
// 27 Nov 2 042,57 EUR, forecast 2 320,88 EUR on the 30th (linear in between:
// 29 Nov 2 228,11 EUR). History: average 16 Nov 543,33 EUR, 29 Nov
// 1 106,67 EUR; Nov 2025 16th 467,50 EUR (parts of the 4th and 11th), 29th 1 060 EUR.

const _orange = Color(0xFFD9731F);
const _red = Color(0xFFB42318);
const _ink = Color(0xFF141416);

Future<void> _pump(WidgetTester tester, {bool history = true}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  AppDatabase? db;
  if (history) {
    db = (await tester.runAsync(() async {
      final d = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(d);
      return d;
    }))!;
  }
  db ??= await tester.runAsync(demoDatabaseWithoutHistory);
  await pumpApp(tester, database: db);
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Évolution'));
  await tester.pumpAndSettle();
}

const _chart = Key('stats.evolution.chart');
const _tip = Key('stats.evolution.tip');

Palette _palette(WidgetTester tester) =>
    tester.element(find.byKey(_chart)).palette;

EvolutionChart _widget(WidgetTester tester) =>
    tester.widget<EvolutionChart>(find.byKey(_chart));

EvolutionLine _line(WidgetTester tester, String id) =>
    _widget(tester).lines.singleWhere((l) => l.id == id);

ChartLegendEntry _entry(WidgetTester tester, String id) => tester
    .widget<ChartLegendEntry>(find.byKey(Key('stats.evolution.legend.$id')));

Offset _dayPoint(WidgetTester tester, int day, {int days = 30}) {
  final r = tester.getRect(find.byKey(_chart));
  final plotLeft = r.left + 48;
  return Offset(
    plotLeft + (day - 1) / (days - 1) * (r.right - plotLeft),
    r.center.dy,
  );
}

String _plain(String s) => s.replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

String _texts(WidgetTester tester, Key key) {
  final texts = find.descendant(
    of: find.byKey(key),
    matching: find.byType(Text),
    matchRoot: true,
  );
  return _plain(
    [for (final w in tester.widgetList<Text>(texts)) w.data ?? ''].join('|'),
  );
}

String _row(WidgetTester tester, String id) =>
    _texts(tester, Key('stats.evolution.tip.row.$id'));

Future<void> _tapDay(WidgetTester tester, int day) async {
  await tester.tapAt(_dayPoint(tester, day));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the cumulative card is white and the chart has its area, grid '
      'and tick colours', (tester) async {
    await _pump(tester);
    final p = _palette(tester);

    final card = find
        .descendant(
          of: find.byKey(const Key('stats.evolution.card')),
          matching: find.byType(Container),
        )
        .first;
    expect(
      (tester.widget<Container>(card).decoration! as BoxDecoration).color,
      const Color(0xFFFFFFFF),
    );
    final chart = _widget(tester);
    expect(chart.areaColor, p.a1.withValues(alpha: 0.7));
    expect(chart.gridColor, p.line);
    expect(chart.tickColor, const Color(0xFF66666E));
  });

  testWidgets('each series has its colour, width and dash in the chart', (
    tester,
  ) async {
    await _pump(tester);
    final p = _palette(tester);

    void check(String id, Color color, double width, List<double>? dash) {
      final l = _line(tester, id);
      expect(l.color, color, reason: id);
      expect(l.strokeWidth, width, reason: id);
      expect(l.dash, dash, reason: id);
      expect(l.opacity, 1.0, reason: id);
    }

    check('thisMonth', _ink, 3, null);
    check('projection', _ink, 2.5, [1, 5]);
    check('average', _orange, 2, null);
    check('lastYear', p.accent, 2, null);
    check('budget', _red, 1.5, [6, 4]);
  });

  testWidgets('the legend entries draw the same stroke as their series', (
    tester,
  ) async {
    await _pump(tester);
    for (final id in [
      'thisMonth',
      'projection',
      'average',
      'lastYear',
      'budget',
    ]) {
      final e = _entry(tester, id);
      final l = _line(tester, id);
      expect(e.color, l.color, reason: id);
      expect(e.strokeWidth, l.strokeWidth, reason: id);
      expect(e.dash, l.dash, reason: id);
    }
  });

  testWidgets('a legend entry is a selectable button at least 36 dp high', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final finder = find.byKey(const Key('stats.evolution.legend.average'));
    expect(tester.getSize(finder).height, greaterThanOrEqualTo(36));
    final data = tester.getSemantics(finder).getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.flagsCollection.isSelected, Tristate.isFalse);
    expect(_plain(data.label), contains('Moy. 3 mois'));
    handle.dispose();
  });

  testWidgets('touching "Moy. 3 mois" puts it forward, a second touch '
      'restores the chart', (tester) async {
    await _pump(tester);
    final avg = find.byKey(const Key('stats.evolution.legend.average'));

    await tester.tap(avg);
    await tester.pumpAndSettle();

    expect(_entry(tester, 'average').selected, isTrue);
    expect(_entry(tester, 'average').dimmed, isFalse);
    for (final id in ['thisMonth', 'projection', 'lastYear', 'budget']) {
      expect(_line(tester, id).opacity, 0.15, reason: id);
      expect(_entry(tester, id).selected, isFalse, reason: id);
      expect(_entry(tester, id).dimmed, isTrue, reason: id);
    }
    expect(_line(tester, 'average').opacity, 1.0);

    await tester.tap(avg);
    await tester.pumpAndSettle();

    for (final id in [
      'thisMonth',
      'projection',
      'average',
      'lastYear',
      'budget',
    ]) {
      expect(_line(tester, id).opacity, 1.0, reason: id);
      expect(_entry(tester, id).selected, isFalse, reason: id);
      expect(_entry(tester, id).dimmed, isFalse, reason: id);
    }
  });

  testWidgets('putting "Ce mois" forward keeps the projection', (tester) async {
    await _pump(tester);

    await tester.tap(find.byKey(const Key('stats.evolution.legend.thisMonth')));
    await tester.pumpAndSettle();

    expect(_line(tester, 'thisMonth').opacity, 1.0);
    expect(_line(tester, 'projection').opacity, 1.0);
    expect(_line(tester, 'average').opacity, 0.15);
    expect(_line(tester, 'lastYear').opacity, 0.15);
    expect(_line(tester, 'budget').opacity, 0.15);
  });

  testWidgets('the help text sits under the legend', (tester) async {
    await _pump(tester);

    expect(
      find.text(
        'Touchez le graphique pour lire un jour, une ligne de la légende '
        'pour isoler sa courbe.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('touching the chart on 16 Nov opens a bubble with the cumuls of '
      'that day', (tester) async {
    await _pump(tester);
    expect(find.byKey(_tip), findsNothing);

    await _tapDay(tester, 16);

    expect(find.byKey(_tip), findsOneWidget);
    expect(_texts(tester, const Key('stats.evolution.tip.date')), '16 nov.');
    expect(_row(tester, 'thisMonth'), 'Ce mois|1 735 €');
    expect(_row(tester, 'average'), 'Moy. 3 mois|543 €');
    expect(_row(tester, 'lastYear'), 'Nov. 2025|468 €');
    expect(
      find.byKey(const Key('stats.evolution.tip.row.projection')),
      findsNothing,
    );
    expect(_widget(tester).selectedDay, 16);
    final box = tester.widget<Container>(find.byKey(_tip));
    final deco = box.decoration! as BoxDecoration;
    expect(deco.color, _ink);
    expect(deco.borderRadius, BorderRadius.circular(12));
    final dot = tester.widget<Container>(
      find.byKey(const Key('stats.evolution.tip.row.average.dot')),
    );
    expect((dot.decoration! as BoxDecoration).color, _orange);
  });

  testWidgets('on 29 Nov the bubble says "prévu" and the line is '
      '"Projection"', (tester) async {
    await _pump(tester);

    await _tapDay(tester, 29);

    expect(
      _texts(tester, const Key('stats.evolution.tip.date')),
      '29 nov. · prévu',
    );
    expect(_row(tester, 'projection'), 'Projection|2 228 €');
    expect(_row(tester, 'average'), 'Moy. 3 mois|1 097 €');
    expect(_row(tester, 'lastYear'), 'Nov. 2025|1 060 €');
    expect(
      find.byKey(const Key('stats.evolution.tip.row.thisMonth')),
      findsNothing,
    );
  });

  testWidgets('on today the bubble says "aujourd\'hui"', (tester) async {
    await _pump(tester);

    await _tapDay(tester, 27);

    expect(
      _texts(tester, const Key('stats.evolution.tip.date')),
      '27 nov. · aujourd\'hui',
    );
    expect(_row(tester, 'thisMonth'), 'Ce mois|2 043 €');
  });

  testWidgets('sliding a finger changes the day', (tester) async {
    await _pump(tester);

    final g = await tester.startGesture(_dayPoint(tester, 5));
    await tester.pump();
    await g.moveTo(_dayPoint(tester, 16));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();

    expect(_texts(tester, const Key('stats.evolution.tip.date')), '16 nov.');
  });

  testWidgets('the bubble sits on the side opposite the finger', (
    tester,
  ) async {
    await _pump(tester);
    final r = tester.getRect(find.byKey(_chart));

    await _tapDay(tester, 3);
    expect(tester.getCenter(find.byKey(_tip)).dx, greaterThan(r.center.dx));

    await _tapDay(tester, 27);
    expect(tester.getCenter(find.byKey(_tip)).dx, lessThan(r.center.dx));
  });

  testWidgets('touching the same day again, or outside the chart, closes the '
      'bubble', (tester) async {
    await _pump(tester);

    await _tapDay(tester, 16);
    expect(find.byKey(_tip), findsOneWidget);
    await _tapDay(tester, 16);
    expect(find.byKey(_tip), findsNothing);

    await _tapDay(tester, 16);
    expect(find.byKey(_tip), findsOneWidget);
    await tester.tap(find.text('Dépenses par jour'));
    await tester.pumpAndSettle();
    expect(find.byKey(_tip), findsNothing);
  });

  testWidgets('without history there is no average or last-year series', (
    tester,
  ) async {
    await _pump(tester, history: false);

    final ids = [for (final l in _widget(tester).lines) l.id];
    expect(ids, containsAll(['thisMonth', 'projection', 'budget']));
    expect(ids, isNot(contains('average')));
    expect(ids, isNot(contains('lastYear')));
    for (final id in ['average', 'lastYear']) {
      expect(
        find.byKey(Key('stats.evolution.legend.$id')),
        findsNothing,
        reason: id,
      );
    }

    await _tapDay(tester, 16);

    expect(_row(tester, 'thisMonth'), 'Ce mois|1 735 €');
    for (final id in ['average', 'lastYear']) {
      expect(
        find.byKey(Key('stats.evolution.tip.row.$id')),
        findsNothing,
        reason: id,
      );
    }
  });

  testWidgets('the chart has a semantic summary and the bubble is a live '
      'region', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);

    final label = _plain(tester.getSemantics(find.byKey(_chart)).label);
    expect(label, contains('Cumul des dépenses de novembre'));
    expect(label, contains('2 043 € au 27'));
    expect(label, contains('2 321 € prévus'));
    expect(label, contains('moyenne 3 mois 1 097 €'));
    expect(label, contains('novembre 2025 1 060 €'));

    await _tapDay(tester, 16);
    final data = tester.getSemantics(find.byKey(_tip)).getSemanticsData();
    expect(data.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });
}
